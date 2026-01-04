import Flutter
import UIKit
import Nasapp  // Go 编译的 xcframework

@main
@objc class AppDelegate: FlutterAppDelegate {
    // 通信通道名称，必须与 Flutter 端 (nas_bridge.dart) 保持一致
    private let CHANNEL = "com.example.nas_app/libp2p"
    
    // NAS 消息推送通道
    private let NAS_MSG_CHANNEL = "com.example.nas_app/stream/nasMsg"
    
    // 持有 Go 节点的实例
    private var node: NasappMobileNode?
    
    // EventChannel sink，用于向 Flutter 推送消息
    private var nasMsgSink: FlutterEventSink?
    
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        let controller = window?.rootViewController as! FlutterViewController
        
        // 设置 EventChannel，用于 NAS 消息推送
        let eventChannel = FlutterEventChannel(name: NAS_MSG_CHANNEL, binaryMessenger: controller.binaryMessenger)
        eventChannel.setStreamHandler(NasMsgStreamHandler(appDelegate: self))
        
        // 设置 MethodChannel 处理器
        let methodChannel = FlutterMethodChannel(name: CHANNEL, binaryMessenger: controller.binaryMessenger)
        methodChannel.setMethodCallHandler { [weak self] (call, result) in
            self?.handleMethodCall(call: call, result: result)
        }
        
        GeneratedPluginRegistrant.register(with: self)
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
    
    override func applicationWillTerminate(_ application: UIApplication) {
        // App 终止时清理 Go 节点
        do {
            try node?.stop()
            node = nil
            print("Go 节点已在 applicationWillTerminate 中清理")
        } catch {
            print("清理 Go 节点失败: \(error.localizedDescription)")
        }
        super.applicationWillTerminate(application)
    }
    
    private func handleMethodCall(call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "generatePrivateKey":
            do {
                var error: NSError?
                let keyBytes = NasappGeneratePrivateKey(&error)
                if let err = error {
                    result(FlutterError(code: "GEN_KEY_FAILED", message: "生成私钥失败: \(err.localizedDescription)", details: nil))
                } else {
                    result(keyBytes)
                }
            }
            
        case "startHost":
            let args = call.arguments as? [String: Any]
            let privKey = args?["privKey"] as? FlutterStandardTypedData
            
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                do {
                    if self?.node == nil {
                        self?.node = NasappNewMobileNode()
                        // 设置消息回调处理器
                        self?.node?.setMessageHandler(MessageHandlerImpl(appDelegate: self))
                    }
                    
                    var error: NSError?
                    let hostResult = self?.node?.startHost(privKey?.data, error: &error)
                    
                    if let err = error {
                        DispatchQueue.main.async {
                            result(FlutterError(code: "START_FAILED", message: "启动节点失败: \(err.localizedDescription)", details: nil))
                        }
                        return
                    }
                    
                    let resultMap: [String: Any?] = [
                        "peerID": hostResult?.peerID,
                        "privKeyBytes": hostResult?.privKeyBytes,
                        "isNewKey": hostResult?.isNewKey ?? false
                    ]
                    DispatchQueue.main.async {
                        result(resultMap)
                    }
                } catch {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "START_FAILED", message: "启动节点失败: \(error.localizedDescription)", details: nil))
                    }
                }
            }
            
        case "connectToRelay":
            let args = call.arguments as? [String: Any]
            let relayAddr = args?["relayAddr"] as? String ?? ""
            guard let nasPeerID = args?["nasPeerID"] as? String else {
                result(FlutterError(code: "INVALID_ARGS", message: "NAS PeerID 为必填项", details: nil))
                return
            }
            
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let node = self?.node else {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "NODE_NOT_STARTED", message: "节点必须先启动", details: nil))
                    }
                    return
                }
                
                do {
                    var error: NSError?
                    let success = node.connectToRelay(relayAddr, nasPeerID: nasPeerID, error: &error)
                    if let err = error {
                        DispatchQueue.main.async {
                            result(FlutterError(code: "CONNECT_FAILED", message: "连接中继失败: \(err.localizedDescription)", details: nil))
                        }
                    } else {
                        DispatchQueue.main.async {
                            result(success)
                        }
                    }
                }
            }
            
        case "reconnectToRelay":
            let args = call.arguments as? [String: Any]
            let relayAddr = args?["relayAddr"] as? String ?? ""
            let nasPeerID = args?["nasPeerID"] as? String ?? ""
            
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let node = self?.node else {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "NODE_NOT_STARTED", message: "节点必须先启动", details: nil))
                    }
                    return
                }
                
                do {
                    var error: NSError?
                    node.reconnectToRelay(relayAddr, nasPeerID: nasPeerID, error: &error)
                    if let err = error {
                        DispatchQueue.main.async {
                            result(FlutterError(code: "RECONNECT_FAILED", message: "重连失败: \(err.localizedDescription)", details: nil))
                        }
                    } else {
                        DispatchQueue.main.async {
                            result(nil)
                        }
                    }
                }
            }
            
        case "startProxy":
            let args = call.arguments as? [String: Any]
            guard let proxyPort = args?["proxyPort"] as? Int else {
                result(FlutterError(code: "INVALID_ARGS", message: "代理端口为必填项", details: nil))
                return
            }
            
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let node = self?.node else {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "NODE_NOT_STARTED", message: "节点必须先启动才能启动代理", details: nil))
                    }
                    return
                }
                
                do {
                    var error: NSError?
                    node.startProxy(Int64(proxyPort), error: &error)
                    if let err = error {
                        DispatchQueue.main.async {
                            result(FlutterError(code: "START_PROXY_FAILED", message: err.localizedDescription, details: nil))
                        }
                    } else {
                        DispatchQueue.main.async {
                            result(nil)
                        }
                    }
                }
            }
            
        case "stopProxy":
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let node = self?.node else {
                    DispatchQueue.main.async {
                        result(nil)
                    }
                    return
                }
                
                do {
                    var error: NSError?
                    node.stopProxy(&error)
                    if let err = error {
                        DispatchQueue.main.async {
                            result(FlutterError(code: "STOP_PROXY_FAILED", message: err.localizedDescription, details: nil))
                        }
                    } else {
                        DispatchQueue.main.async {
                            result(nil)
                        }
                    }
                }
            }
            
        case "stopNode":
            do {
                try node?.stop()
                node = nil
                result(nil)
            } catch {
                result(FlutterError(code: "STOP_ERROR", message: "停止节点失败: \(error.localizedDescription)", details: nil))
            }
            
        case "isConnected":
            do {
                let connected = node?.isConnected() ?? false
                result(connected)
            } catch {
                result(FlutterError(code: "CHECK_FAILED", message: "检查连接状态失败: \(error.localizedDescription)", details: nil))
            }
            
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    // 供 MessageHandler 调用，推送消息到 Flutter
    func sendNasMessage(protocol: String?, message: String?) {
        DispatchQueue.main.async { [weak self] in
            self?.nasMsgSink?([
                "protocol": protocol ?? "",
                "message": message ?? ""
            ])
        }
    }
    
    func setNasMsgSink(_ sink: FlutterEventSink?) {
        nasMsgSink = sink
    }
}

// MARK: - EventChannel StreamHandler
class NasMsgStreamHandler: NSObject, FlutterStreamHandler {
    weak var appDelegate: AppDelegate?
    
    init(appDelegate: AppDelegate?) {
        self.appDelegate = appDelegate
    }
    
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        appDelegate?.setNasMsgSink(events)
        print("NAS 消息通道已连接")
        return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        appDelegate?.setNasMsgSink(nil)
        print("NAS 消息通道已断开")
        return nil
    }
}

// MARK: - Go MessageHandler 实现
class MessageHandlerImpl: NSObject, NasappMessageHandlerProtocol {
    weak var appDelegate: AppDelegate?
    
    init(appDelegate: AppDelegate?) {
        self.appDelegate = appDelegate
    }
    
    func onMessage(_ protocol_: String?, message: String?) {
        print("[NasMsg] 协议: \(protocol_ ?? ""), 消息: \(message ?? "")")
        appDelegate?.sendNasMessage(protocol: protocol_, message: message)
    }
}
