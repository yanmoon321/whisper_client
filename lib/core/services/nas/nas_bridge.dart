import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum NasNodeState { stopped, starting, running }

// ============================================================================
// NAS 消息系统 - 注册表模式
// ============================================================================

/// NAS 消息基类
/// 所有 NAS 推送的消息类型都需要实现此接口
abstract class NasMsg {
  /// 消息类型标识（对应 MsgType 字段）
  String get msgType;
}

/// NAS 消息类型常量
class NasMsgType {
  static const String transProgress = 'MsgTransProgress';
  // 后续添加新类型只需在这里加常量，然后注册解析器
}

/// NAS 消息解析器注册表
/// 使用注册表模式，新增消息类型只需：
/// 1. 定义消息类（实现 NasMsg）
/// 2. 调用 NasMsgRegistry.register() 注册解析器
class NasMsgRegistry {
  /// 解析器映射表: MsgType -> fromJson 函数
  static final Map<String, NasMsg Function(Map<String, dynamic>)> _parsers = {};

  /// 是否已初始化
  static bool _initialized = false;

  /// 注册消息解析器
  static void register<T extends NasMsg>(
    String msgType,
    T Function(Map<String, dynamic>) parser,
  ) {
    _parsers[msgType] = parser;
  }

  /// 初始化所有解析器（App 启动时调用一次）
  static void init() {
    if (_initialized) return;
    // 注册所有消息类型的解析器
    register(NasMsgType.transProgress, TransferProgressMsg.fromJson);
    // 后续新增类型只需加一行: register(NasMsgType.xxx, XxxMsg.fromJson);
    _initialized = true;
  }

  /// 根据 MsgType 查找对应的解析器并调用
  static NasMsg? parse(String msgType, Map<String, dynamic> json) {
    final parser = _parsers[msgType];
    if (parser == null) {
      debugPrint('[NasMsgRegistry] 未注册的消息类型: $msgType');
      return null;
    }
    return parser(json);
  }

  /// 检查是否支持某消息类型
  static bool supports(String msgType) => _parsers.containsKey(msgType);
}

// ============================================================================
// 传输状态枚举
// ============================================================================

/// NAS 传输状态枚举（与后端 TransferState 对应）
enum NasTransferState {
  idle, // 空闲/等待中
  active, // 正在传输
  paused, // 已暂停
  completed, // 已完成
  failed, // 失败
  cancelled, // 已取消
  unknown, // 未知状态
}

/// 从字符串解析 NasTransferState
NasTransferState parseNasTransferState(dynamic value) {
  if (value == null) return NasTransferState.unknown;
  final str = value.toString().toLowerCase();
  switch (str) {
    case 'idle':
      return NasTransferState.idle;
    case 'active':
      return NasTransferState.active;
    case 'paused':
      return NasTransferState.paused;
    case 'completed':
      return NasTransferState.completed;
    case 'failed':
      return NasTransferState.failed;
    case 'cancelled':
      return NasTransferState.cancelled;
    default:
      return NasTransferState.unknown;
  }
}

// ============================================================================
// 具体消息类型
// ============================================================================

/// TransferProgressMsg - NAS 推送的传输进度消息
class TransferProgressMsg implements NasMsg {
  @override
  String get msgType => NasMsgType.transProgress;

  final String sessionId; // 传输会话 ID
  final String userPeerId; // 用户节点 PeerID
  final double progress; // 进度百分比 (0-100)
  final double speed; // 传输速度 (bytes/s)
  final String statusRaw; // 原始状态字符串
  final NasTransferState status; // 解析后的状态枚举

  TransferProgressMsg({
    required this.sessionId,
    required this.userPeerId,
    required this.progress,
    required this.speed,
    required this.statusRaw,
    required this.status,
  });

  factory TransferProgressMsg.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];
    return TransferProgressMsg(
      sessionId: json['sessionid'] as String? ?? '',
      userPeerId: json['userPeerId'] as String? ?? '',
      progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
      speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
      statusRaw: rawStatus?.toString() ?? '',
      status: parseNasTransferState(rawStatus),
    );
  }

  /// 是否正在传输
  bool get isActive => status == NasTransferState.active;

  /// 是否已完成
  bool get isCompleted => status == NasTransferState.completed;

  /// 是否失败或取消
  bool get isFailed =>
      status == NasTransferState.failed || status == NasTransferState.cancelled;

  @override
  String toString() =>
      'TransferProgressMsg(sessionId: $sessionId, progress: ${progress.toInt()}%, speed: ${(speed / 1024).toStringAsFixed(1)}KB/s, status: $statusRaw)';
}

// ============================================================================
// NAS 消息事件
// ============================================================================

/// NAS 消息事件（原始事件包装）
class NasMessageEvent {
  final String protocol;
  final String message;

  NasMessageEvent({required this.protocol, required this.message});

  factory NasMessageEvent.fromMap(Map<dynamic, dynamic> map) {
    return NasMessageEvent(
      protocol: map['protocol'] as String? ?? '',
      message: map['message'] as String? ?? '',
    );
  }

  /// 解析消息内容，自动根据 MsgType 返回对应类型的消息对象
  /// NAS 发送格式: { "MsgType": "xxx", "MsgData": "base64..." }
  NasMsg? parseMessage() {
    try {
      final json = jsonDecode(message) as Map<String, dynamic>;
      final msgType = json['MsgType'] as String?;
      final msgDataBase64 = json['MsgData'] as String?;

      if (msgType == null || msgDataBase64 == null || msgDataBase64.isEmpty) {
        return null;
      }

      // 解码 Base64 数据
      final msgDataBytes = base64Decode(msgDataBase64);
      final dataJson =
          jsonDecode(utf8.decode(msgDataBytes)) as Map<String, dynamic>;

      // 使用注册表解析
      return NasMsgRegistry.parse(msgType, dataJson);
    } catch (e) {
      debugPrint('[NasMsg] 解析消息失败: $e');
      return null;
    }
  }

  @override
  String toString() =>
      'NasMessageEvent(protocol: $protocol, message: $message)';
}

/// NasBridge (Go Implementation Replacement)
///
/// Replaces the WebView+JS implementation with a Go-based libp2p node.
/// Uses MethodChannel to communicate with the Go node running via gomobile.
class NasBridge {
  static const MethodChannel _channel = MethodChannel(
    'com.whisper.client/libp2p',
  );

  // NAS 消息推送通道
  // 1. EventChannel 创建一个 Stream（类似 JS 的 EventEmitter）
  static const EventChannel _nasMsgChannel = EventChannel(
    'com.whisper.client/stream/nasMsg',
  );

  // NAS 消息流（原始 EventChannel 流）
  static Stream<NasMessageEvent>? _rawNasMsgStream;
  static StreamSubscription<NasMessageEvent>?
  _nasMsgSubscription; //是静态变量，通常不需要手动 _nasMsgController.close()

  // ============================================================================
  // 消息广播流（通用流模式）
  // ============================================================================

  /// 通用消息广播控制器（所有类型的消息）
  static final _nasMsgController = StreamController<NasMsg>.broadcast();

  /// 通用消息流（供外部订阅所有类型消息）
  static Stream<NasMsg> get nasMsgStream => _nasMsgController.stream;

  /// 传输进度流（从通用消息流中过滤出来的传输进度流）
  static Stream<TransferProgressMsg> get transferProgressStream => nasMsgStream
      .where((msg) => msg is TransferProgressMsg)
      .cast<TransferProgressMsg>();

  // 后续新增类型只需加一行:
  // static Stream<FileChangedMsg> get fileChangedStream =>
  //     nasMsgStream.where((msg) => msg is FileChangedMsg).cast<FileChangedMsg>();

  /// 获取原始 NAS 消息流（内部使用）
  static Stream<NasMessageEvent> get _rawEventStream {
    _rawNasMsgStream ??= _nasMsgChannel.receiveBroadcastStream().map(
      (event) => NasMessageEvent.fromMap(event as Map<dynamic, dynamic>),
    );
    return _rawNasMsgStream!;
  }

  /// 开始监听 NAS 消息
  static void startListeningNasMsg() {
    if (_nasMsgSubscription != null) {
      debugPrint('[NasBridge] NAS 消息监听已存在，跳过');
      return;
    }

    // 确保消息解析器已初始化
    NasMsgRegistry.init();

    // 订阅监听
    _nasMsgSubscription = _rawEventStream.listen(
      (event) {
        debugPrint('[NasMsg] 协议: ${event.protocol}');

        // 使用注册表模式解析消息
        final msg = event.parseMessage();

        if (msg == null) {
          debugPrint('[NasMsg] 未知消息: ${event.message}');
          return;
        }

        // 广播到通用消息流（所有订阅者自动收到）
        _nasMsgController.add(msg);

        // 调试日志
        if (msg is TransferProgressMsg) {
          debugPrint('[NasMsg] 传输进度: $msg');
        }
      },
      onError: (error) {
        debugPrint('[NasMsg] 错误: $error');
        // 广播错误到通用流（所有派生流自动收到）
        _nasMsgController.addError(error);
      },
      onDone: () {
        debugPrint('[NasMsg] 消息流已关闭');
        _nasMsgSubscription = null; // 只清理订阅引用
        // 不调用 _nasMsgController.close()
        // 因为下次 startListeningNasMsg() 时还需要用这个 controller
      },
    );

    debugPrint('[NasBridge] 开始监听 NAS 消息');
  }

  /// 停止监听 NAS 消息
  static void stopListeningNasMsg() {
    _nasMsgSubscription?.cancel();
    _nasMsgSubscription = null;
    debugPrint('[NasBridge] 停止监听 NAS 消息');
  }

  static const _storage = FlutterSecureStorage();
  static const _kPrivateKeyKey = 'nas_libp2p_private_key';

  static final String _defaultNasHttpHost =
      '192.168.0.120:18080'; // 默认 NAS HTTP 地址
  static String get defaultNasHttpHost => _defaultNasHttpHost;

  static String _currentNasHttpHost = '192.168.0.120:18080'; // 当前 NAS HTTP 地址
  static String get currentNasHttpHost => _currentNasHttpHost;

  static const String _defaultNasPeerID =
      'QmdRtvLUo8FvhwX5mCgzu6e4qXM7cx6uL5Y8vmJpsYq4CE'; // 默认 NAS 设备的 PeerID
  static String get defaultNasPeerId => _defaultNasPeerID;

  static String? _lastTargetNasPeerId; // 记录上次连接的 NAS PeerID，用于幂等性检查

  static String? _appPeerId; // 本机 App 节点 PeerID
  static String? get appPeerId => _appPeerId;

  static NasNodeState _state = NasNodeState.stopped; // 节点状态机

  // Go 本地代理使用的端口
  static int _proxyPort = 12231;
  static int get proxyPort => _proxyPort;

  static bool get isReady => _state == NasNodeState.running;

  // static String get defaultNasHttpHost => _defaultNasHttpHost;

  static const _kDirTreeKey = 'nas_dir_tree_cache';
  static List<Map<String, dynamic>>? _dirTree;
  static List<Map<String, dynamic>>? get dirTree => _dirTree;

  /// 设置目录树并持久化到本地存储
  /// 自动将嵌套的 subnodes 结构扁平化为一维数组
  static Future<void> setDirTree(List<Map<String, dynamic>> tree) async {
    // 扁平化嵌套结构
    final flatTree = _flattenTree(tree);
    _dirTree = flatTree;

    // 持久化到本地存储
    try {
      final jsonStr = jsonEncode(flatTree);
      await _storage.write(key: _kDirTreeKey, value: jsonStr);
    } catch (e) {
      debugPrint('[NasBridge] 目录树缓存失败: $e');
    }
  }

  /// 递归扁平化目录树
  /// 将嵌套的 subnodes 结构转换为一维数组
  static List<Map<String, dynamic>> _flattenTree(
    List<Map<String, dynamic>> nodes,
  ) {
    final result = <Map<String, dynamic>>[];

    for (final node in nodes) {
      // 复制节点数据（不包含 subnodes）
      final flatNode = Map<String, dynamic>.from(node);
      flatNode.remove('subnodes'); // 移除 subnodes 字段
      result.add(flatNode);

      // 递归处理子节点
      final subnodes = node['subnodes'];
      if (subnodes is List && subnodes.isNotEmpty) {
        final subList = subnodes.cast<Map<String, dynamic>>();
        result.addAll(_flattenTree(subList));
      }
    }

    return result;
  }

  /// 从本地存储加载目录树缓存
  static Future<List<Map<String, dynamic>>?> loadDirTreeCache() async {
    try {
      final jsonStr = await _storage.read(key: _kDirTreeKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        _dirTree = decoded.cast<Map<String, dynamic>>();
        debugPrint('[NasBridge] 从本地加载目录树缓存，共 ${_dirTree!.length} 项');
        return _dirTree;
      }
    } catch (e) {
      debugPrint('[NasBridge] 加载目录树缓存失败: $e');
    }
    return null;
  }

  /// 清除目录树缓存（登出时调用）
  static Future<void> clearDirTreeCache() async {
    _dirTree = null;
    try {
      await _storage.delete(key: _kDirTreeKey);
      debugPrint('[NasBridge] 目录树缓存已清除');
    } catch (e) {
      debugPrint('[NasBridge] 清除目录树缓存失败: $e');
    }
  }

  // Compatibility method
  static List<Map<String, dynamic>> deriveStoragesFromTree(
    List<Map<String, dynamic>> tree,
  ) {
    final seen = <String>{};
    final vols = <Map<String, dynamic>>[];
    for (final n in tree) {
      final sn = (n['storagename']?.toString()) ?? '';
      final uuid = (n['uuid']?.toString()) ?? '';
      if (sn.isEmpty || uuid.isEmpty) continue;
      if (seen.add(sn)) {
        vols.add({'name': sn, 'uuid': uuid});
      }
    }
    return vols;
  }

  static Future<void> ensureInitialized() async {
    // No initialization needed for MethodChannel
  }

  /// 重置 NasBridge 状态（App 启动时调用）
  /// 确保 Flutter 层状态与 Go 层同步
  static void resetState() {
    debugPrint('[NasBridge] 重置状态...');
    _state = NasNodeState.stopped;
    _appPeerId = null;
    _lastTargetNasPeerId = null;
    debugPrint('[NasBridge] 状态已重置');
  }

  static Future<void> startLibp2p({int proxyPort = 12231}) async {
    try {
      _state = NasNodeState.starting;
      _proxyPort = proxyPort;

      // 0. 尝试读取已保存的私钥
      Uint8List? privKey;
      final storedKey = await _storage.read(key: _kPrivateKeyKey);
      if (storedKey != null) {
        privKey = base64Decode(storedKey);
        debugPrint('[NasBridge] 使用已保存的私钥');
      } else {
        debugPrint('[NasBridge] 未找到私钥，将由 Go 端生成');
      }

      debugPrint('[NasBridge] 启动 Go Host...');
      final result = await _channel.invokeMethod('startHost', {
        'privKey': privKey,
      });

      // 解析返回结果
      if (result is Map) {
        _appPeerId = result['peerID'] as String?;
        final isNewKey = result['isNewKey'] as bool? ?? false;
        final newPrivKeyBytes = result['privKeyBytes'] as Uint8List?;

        // 如果是新生成的私钥，保存到本地
        if (isNewKey && newPrivKeyBytes != null) {
          await _storage.write(
            key: _kPrivateKeyKey,
            value: base64Encode(newPrivKeyBytes),
          );
          debugPrint('[NasBridge] 新私钥已保存');
        }
      } else {
        // 兼容旧版本返回格式
        _appPeerId = result as String?;
      }

      debugPrint('[NasBridge] Host 启动成功，节点ID: $_appPeerId');

      // 自动开始监听 NAS 消息
      startListeningNasMsg();

      // Host only; proxy will be started on demand when relay path is used
      _lastTargetNasPeerId = null;
      _state = NasNodeState.running;
    } on PlatformException catch (e) {
      _state = NasNodeState.stopped;
      debugPrint("[NasBridge] 启动 Go 节点失败: '${e.message}'.");
      rethrow;
    }
  }

  static Future<void> startProxy({int? proxyPort}) async {
    final port = proxyPort ?? _proxyPort;
    debugPrint('[NasBridge] startProxy 调用，当前状态: $_state');

    // 确保 Host 已启动，避免 NODE_NOT_STARTED
    if (_state == NasNodeState.stopped) {
      debugPrint('[NasBridge] 节点未启动，先启动 libp2p...');
      await startLibp2p(proxyPort: port);
    } else if (_state == NasNodeState.starting) {
      debugPrint('[NasBridge] 节点正在启动，等待就绪...');
      await waitLibp2pReady();
    }

    try {
      await _channel.invokeMethod('startProxy', {'proxyPort': port});
      debugPrint('[NasBridge] Proxy 启动成功，端口: $port');
    } catch (e) {
      debugPrint('[NasBridge] Proxy 启动失败: $e');
      // 如果是 NODE_NOT_STARTED 错误，重置状态并重试
      if (e.toString().contains('NODE_NOT_STARTED')) {
        debugPrint('[NasBridge] 检测到节点未启动，重置状态并重试...');
        _state = NasNodeState.stopped;
        await startLibp2p(proxyPort: port);
        await _channel.invokeMethod('startProxy', {'proxyPort': port});
        debugPrint('[NasBridge] Proxy 重试启动成功');
      } else {
        rethrow;
      }
    }
  }

  static Future<void> stopProxy() async {
    try {
      await _channel.invokeMethod('stopProxy');
    } catch (e) {
      debugPrint('[NasBridge] 停止代理失败: $e');
    }
  }

  /// 仅获取 App PeerID，如果节点未启动则启动 Host (但不启动 Proxy)
  static Future<String?> getAppPeerId() async {
    if (_appPeerId != null) return _appPeerId;

    try {
      // 尝试读取已保存的私钥
      Uint8List? privKey;
      final storedKey = await _storage.read(key: _kPrivateKeyKey);
      if (storedKey != null) {
        privKey = base64Decode(storedKey);
      }

      final result = await _channel.invokeMethod('startHost', {
        'privKey': privKey,
      });

      // 解析返回结果
      if (result is Map) {
        _appPeerId = result['peerID'] as String?;
        final isNewKey = result['isNewKey'] as bool? ?? false;
        final newPrivKeyBytes = result['privKeyBytes'] as Uint8List?;

        // 如果是新生成的私钥，保存到本地
        if (isNewKey && newPrivKeyBytes != null) {
          await _storage.write(
            key: _kPrivateKeyKey,
            value: base64Encode(newPrivKeyBytes),
          );
          debugPrint('[NasBridge] getAppPeerId: 新私钥已保存');
        }
      } else {
        _appPeerId = result as String?;
      }

      debugPrint('[NasBridge] getAppPeerId success: $_appPeerId');
      return _appPeerId;
    } catch (e) {
      debugPrint('[NasBridge] getAppPeerId error: $e');
    }
    return null;
  }

  static void setCurrentNasHttpHost(String host) {
    _currentNasHttpHost = host.trim().isEmpty
        ? _defaultNasHttpHost
        : host.trim();
  }

  /// 检查是否已连接到目标 NAS 节点 (P2P 连接状态)
  static Future<bool> isConnectedToTarget() async {
    if (_state != NasNodeState.running) return false;
    try {
      final bool connected = await _channel.invokeMethod('isConnected');
      return connected;
    } catch (e) {
      debugPrint('[NasBridge] 检查目标连接失败: $e');
      return false;
    }
  }

  /// 等待本地 Libp2p 节点就绪 (本地状态)
  /// 仅检查本地节点是否已启动并获得 PeerID
  static Future<bool> waitLibp2pReady({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final start = DateTime.now();
    while (DateTime.now().difference(start) < timeout) {
      if (_state == NasNodeState.running && _appPeerId != null) {
        return true;
      }
      // 尝试主动检查
      if (await getAppPeerId() != null) {
        return true;
      }
      await Future.delayed(const Duration(milliseconds: 500));
    }
    debugPrint('[NasBridge] 等待本地节点就绪超时');
    return false;
  }

  // 移除 mDNS 相关方法

  /// 连接到中继
  /// [peerId] NAS 的 PeerID
  /// [relayAddr] 中继节点地址，如果为空则使用默认地址
  /// [forceReconnect] 是否强制重新连接（网络切换时使用）
  static Future<({bool success, String message})> connectToRelay(
    String peerId, {
    String? relayAddr,
    int proxyPort = 12231,
    bool forceReconnect = false,
  }) async {
    // 如果节点没启动，先启动
    if (_state == NasNodeState.stopped) {
      try {
        await startLibp2p(proxyPort: proxyPort);
      } catch (e) {
        return (success: false, message: '节点启动失败: $e');
      }
    }

    try {
      bool needConnect = true;

      // 1. 智能连接检查（强制重连时跳过）
      if (!forceReconnect &&
          _state == NasNodeState.running &&
          _lastTargetNasPeerId == peerId) {
        debugPrint('[NasBridge] Go 节点运行中且目标 PeerID 未改变，检查连接状态...');
        if (await isConnectedToTarget()) {
          debugPrint('[NasBridge] 连接已存在，无需重连');
          needConnect = false;
        } else {
          debugPrint('[NasBridge] 连接检查失败，尝试重新连接');
          needConnect = true;
        }
      }

      // 强制重连时，清除上次连接记录
      if (forceReconnect) {
        debugPrint('[NasBridge] 强制重连模式，清除旧连接状态');
        _lastTargetNasPeerId = null;
      }

      if (needConnect) {
        // 修复：如果是强制重连，使用 reconnectToRelay 方法（Go 端会将 force 设置为 true）
        if (forceReconnect) {
          debugPrint('[NasBridge] 强制重连模式，调用 Go reconnectToRelay: $peerId');
          try {
            await _channel.invokeMethod('reconnectToRelay', {
              'relayAddr': relayAddr ?? '',
              'nasPeerID': peerId,
            });
            _lastTargetNasPeerId = peerId;
            return (success: true, message: '已重连 NAS (Relay)');
          } catch (e) {
            return (success: false, message: '重连异常: $e');
          }
        }

        debugPrint('[NasBridge] 调用 Go 连接中继: $peerId, relayAddr: $relayAddr');
        // 注意：当前使用兼容版本，只传nasPeerID
        final bool success = await _channel.invokeMethod('connectToRelay', {
          'nasPeerID': peerId,
          'relayAddr': relayAddr ?? '',
        });
        if (!success) {
          return (success: false, message: 'Go 返回连接失败');
        }
        _lastTargetNasPeerId = peerId;
      }

      return (success: true, message: '已连接 NAS (Relay)');
    } catch (e) {
      final msg = '连接异常: $e';
      return (success: false, message: msg);
    }
  }

  /// 重新连接到中继
  /// [relayAddr] 中继节点地址，如果为空则使用默认地址
  static Future<({bool success, String message})> reconnectToRelay({
    String? relayAddr,
  }) async {
    if (_state != NasNodeState.running) {
      return (success: false, message: '节点未运行');
    }

    try {
      debugPrint('[NasBridge] 调用 Go 重新连接中继: relayAddr: $relayAddr');
      await _channel.invokeMethod('reconnectToRelay', {
        'relayAddr': relayAddr ?? '',
        'nasPeerID': '',
      });
      return (success: true, message: '重连成功');
    } catch (e) {
      final msg = '重连异常: $e';
      return (success: false, message: msg);
    }
  }

  /// 刷新监听地址（网络变化时调用）
  /// 用于 WiFi 断开重连后重新监听新的内网 IP，支持打洞
  static Future<void> refreshListenAddrs() async {
    if (_state != NasNodeState.running) {
      debugPrint('[NasBridge] 节点未运行，跳过刷新监听地址');
      return;
    }

    try {
      debugPrint('[NasBridge] 刷新监听地址...');
      await _channel.invokeMethod('refreshListenAddrs');
      debugPrint('[NasBridge] 监听地址刷新完成');
    } catch (e) {
      debugPrint('[NasBridge] 刷新监听地址失败: $e');
    }
  }

  /// 连接信息类
  /// 用于判断当前是 LAN 直连、打洞直连还是中继连接
  /// 连接信息模型
  static Future<ConnectionInfo?> getConnectionInfo() async {
    if (_state != NasNodeState.running) {
      debugPrint('[NasBridge] 节点未运行，无法获取连接信息');
      return null;
    }

    try {
      final result = await _channel.invokeMethod('getConnectionInfo');
      if (result is Map) {
        final map = Map<String, dynamic>.from(result);
        return ConnectionInfo.fromMap(map);
      }
      return null;
    } catch (e) {
      debugPrint('[NasBridge] 获取连接信息失败: $e');
      return null;
    }
  }

  /// 打印当前连接类型（调试用）
  /// 返回值说明：
  /// - disconnected: 未连接
  /// - relay: 中继连接
  /// - direct_lan: 内网直连
  /// - direct_holepunch: 打洞直连（公网）
  static Future<String> printConnectionType() async {
    final info = await getConnectionInfo();
    if (info == null) {
      debugPrint('[NasBridge] 连接类型: disconnected (节点未运行)');
      return 'disconnected';
    }

    final type = info.type;
    final remoteAddr = info.remoteAddr;
    final connectedness = info.connectedness;

    debugPrint('========== 连接信息 ==========');
    debugPrint('连接类型: $type');
    debugPrint('远端地址: $remoteAddr');
    debugPrint('连接状态: $connectedness');
    // 如果是 LAN 连接，不需要打印打洞信息
    if (type == 'direct_lan') {
      debugPrint('连接属性: LAN (内网直连)');
      debugPrint('==============================');
      return type;
    }

    if (info.isRelay) {
      debugPrint('连接属性: Relay (中继)');
    } else if (info.isLan) {
      debugPrint('连接属性: LAN (内网直连)');
    }
    debugPrint('==============================');

    return type;
  }

  static Future<void> dispose() async {
    // 停止监听 NAS 消息
    stopListeningNasMsg();

    try {
      debugPrint('[NasBridge] 正在停止 Go 节点...');
      await _channel.invokeMethod('stopNode');
      _state = NasNodeState.stopped;
      debugPrint('[NasBridge] Go 节点已停止');
    } catch (e) {
      debugPrint('[NasBridge] 停止节点失败: $e');
    }
    _lastTargetNasPeerId = null;
  }
}

/// 连接信息数据类
class ConnectionInfo {
  final String type;
  final String remoteAddr;
  final String connectedness;
  final bool isRelay;
  final bool isLan;
  final String? primaryPath;
  final int availablePathMask;

  ConnectionInfo({
    required this.type,
    required this.remoteAddr,
    required this.connectedness,
    this.isRelay = false,
    this.isLan = false,
    this.primaryPath,
    this.availablePathMask = 0,
  });

  factory ConnectionInfo.fromMap(Map<String, dynamic> map) {
    return ConnectionInfo(
      type: map['type'] as String? ?? 'unknown',
      remoteAddr: map['remoteAddr'] as String? ?? '',
      connectedness: map['connectedness'] as String? ?? 'NotConnected',
      isRelay: map['isRelay'] as bool? ?? false,
      isLan: map['isLan'] as bool? ?? false,
      primaryPath: map['primaryPath'] as String?,
      availablePathMask: map['availablePathMask'] as int? ?? 0,
    );
  }

  @override
  String toString() {
    return 'ConnectionInfo(type: $type, remoteAddr: $remoteAddr, isLan: $isLan, mask: $availablePathMask)';
  }
}
