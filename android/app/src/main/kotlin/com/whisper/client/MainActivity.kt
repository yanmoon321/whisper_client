package com.whisper.client

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel
import nasapp.Nasapp
import nasapp.MobileNode
import nasapp.MessageHandler

class MainActivity: FlutterActivity() {
    // 通信通道名称，必须与 Flutter 端 (nas_bridge.dart) 保持一致
    private val CHANNEL = "com.whisper.client/libp2p"
    
    // NAS 消息推送通道
    private val NAS_MSG_CHANNEL = "com.whisper.client/stream/nasMsg"
    
    // 持有 Go 节点的实例。MobileNode 是 Go 代码中定义的结构体。
    private var node: MobileNode? = null
    
    // EventChannel sink，用于向 Flutter 推送消息
    private var nasMsgSink: EventChannel.EventSink? = null

    override fun onDestroy() {
        // Activity 销毁时清理 Go 节点，避免内存泄漏
        try {
            node?.stop()
            node = null
            android.util.Log.d("MainActivity", "Go 节点已在 onDestroy 中清理")
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "清理 Go 节点失败: ${e.message}")
        }
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // 设置 EventChannel，用于 NAS 消息推送
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, NAS_MSG_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    nasMsgSink = events
                    android.util.Log.d("MainActivity", "NAS 消息通道已连接")
                }
                
                override fun onCancel(arguments: Any?) {
                    nasMsgSink = null
                    android.util.Log.d("MainActivity", "NAS 消息通道已断开")
                }
            }
        )
        
        // 设置 MethodChannel 处理器，监听来自 Flutter 的调用
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                // 0. 生成私钥
                "generatePrivateKey" -> {
                    try {
                        val keyBytes = Nasapp.generatePrivateKey()
                        result.success(keyBytes)
                    } catch (e: Exception) {
                        result.error("GEN_KEY_FAILED", "生成私钥失败: ${e.message}", null)
                    }
                }

                // 1. 启动 P2P Host (不连接)
                // 返回 Map: { peerID: String, privKeyBytes: ByteArray?, isNewKey: Boolean }
                "startHost" -> {
                    val privKey = call.argument<ByteArray>("privKey")
                    Thread {
                        try {
                            if (node == null) {
                                node = Nasapp.newMobileNode()
                                // 设置消息回调处理器
                                node?.setMessageHandler(object : MessageHandler {
                                    override fun onMessage(protocol: String?, message: String?) {
                                        android.util.Log.d("MainActivity", "[NasMsg] 协议: $protocol, 消息: $message")
                                        // 通过 EventChannel 推送到 Flutter
                                        runOnUiThread {
                                            nasMsgSink?.success(mapOf(
                                                "protocol" to protocol,
                                                "message" to message
                                            ))
                                        }
                                    }
                                })
                            }
                            val hostResult = node?.startHost(privKey)
                            val resultMap = hashMapOf<String, Any?>(
                                "peerID" to hostResult?.peerID,
                                "privKeyBytes" to hostResult?.privKeyBytes,
                                "isNewKey" to (hostResult?.isNewKey ?: false)
                            )
                            runOnUiThread { result.success(resultMap) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("START_FAILED", "启动节点失败: ${e.message}", null) }
                        }
                    }.start()
                }

                // 1.5 连接到中继
                "connectToRelay" -> {
                    val relayAddr = call.argument<String>("relayAddr") ?: ""
                    val nasPeerID = call.argument<String>("nasPeerID")
                    if (nasPeerID == null) {
                        result.error("INVALID_ARGS", "NAS PeerID 为必填项", null)
                        return@setMethodCallHandler
                    }
                    Thread {
                        try {
                            if (node == null) {
                                runOnUiThread { result.error("NODE_NOT_STARTED", "节点必须先启动", null) }
                                return@Thread
                            }
                            val success = node?.connectToRelay(relayAddr, nasPeerID)
                            runOnUiThread { result.success(success) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("CONNECT_FAILED", "连接中继失败: ${e.message}", null) }
                        }
                    }.start()
                }

                // 1.6 重新连接到中继
                "reconnectToRelay" -> {
                    val relayAddr = call.argument<String>("relayAddr") ?: ""
                    val nasPeerID = call.argument<String>("nasPeerID") ?: ""
                    Thread {
                        try {
                            if (node == null) {
                                runOnUiThread { result.error("NODE_NOT_STARTED", "节点必须先启动", null) }
                                return@Thread
                            }
                            node?.reconnectToRelay(relayAddr, nasPeerID)
                            runOnUiThread { result.success(null) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("RECONNECT_FAILED", "重连失败: ${e.message}", null) }
                        }
                    }.start()
                }
                
                // 2. 启动本地 HTTP 代理
                "startProxy" -> {
                    val proxyPort = call.argument<Int>("proxyPort")
                    if (proxyPort == null) {
                        result.error("INVALID_ARGS", "代理端口为必填项", null)
                        return@setMethodCallHandler
                    }
                    Thread {
                        try {
                            if (node == null) {
                                runOnUiThread { result.error("NODE_NOT_STARTED", "节点必须先启动才能启动代理", null) }
                                return@Thread
                            }
                            // 调用 Go 的 StartProxy 方法
                            // 注意：gomobile 通常将 Go 的 int 映射为 Kotlin 的 Long，所以这里可能需要 .toLong()
                            node?.startProxy(proxyPort.toLong())
                            runOnUiThread { result.success(null) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("START_PROXY_FAILED", e.message, null) }
                        }
                    }.start()
                }
                // 2.1 停止本地 HTTP 代理
                "stopProxy" -> {
                    Thread {
                        try {
                            if (node == null) {
                                // 节点未启动则直接视为已停止代理（幂等）
                                runOnUiThread { result.success(null) }
                            } else {
                                node?.stopProxy()
                                runOnUiThread { result.success(null) }
                            }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("STOP_PROXY_FAILED", e.message, null) }
                        }
                    }.start()
                }
                
                // 3. 停止节点（可选）
                "stopNode" -> {
                    try {
                        node?.stop()
                        node = null
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("STOP_ERROR", "停止节点失败: ${e.message}", null)
                    }
                }

                // 4. 检查节点是否已连接
                "isConnected" -> {
                    try {
                        val connected = node?.isConnected() ?: false
                        result.success(connected)
                    } catch (e: Exception) {
                        result.error("CHECK_FAILED", "检查连接状态失败: ${e.message}", null)
                    }
                }

                // 5. 刷新监听地址（网络变化时调用）
                "refreshListenAddrs" -> {
                    Thread {
                        try {
                            if (node == null) {
                                runOnUiThread { result.error("NODE_NOT_STARTED", "节点必须先启动", null) }
                                return@Thread
                            }
                            node?.refreshListenAddrs()
                            runOnUiThread { result.success(null) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("REFRESH_FAILED", "刷新监听地址失败: ${e.message}", null) }
                        }
                    }.start()
                }

                // 6. 获取连接信息（用于判断连接类型）
                "getConnectionInfo" -> {
                    try {
                        val info = node?.getConnectionInfo()
                        if (info == null) {
                            result.success(mapOf(
                                "type" to "disconnected",
                                "remoteAddr" to "",
                                "isRelay" to false,
                                "isLan" to false,
                                "connectedness" to "NotConnected"
                            ))
                        } else {
                            result.success(mapOf(
                                "type" to info.type,
                                "primaryPath" to info.primaryPath,
                                "availablePathMask" to info.availablePathMask,
                                "remoteAddr" to info.remoteAddr,
                                "isRelay" to info.isRelay,
                                "isLan" to info.isLan,
                                "connectedness" to info.connectedness
                            ))
                        }
                    } catch (e: Exception) {
                        result.error("GET_INFO_FAILED", "获取连接信息失败: ${e.message}", null)
                    }
                }


                
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
