import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/nas/nas_bridge.dart';

// ============================================================================
// NAS 消息 Riverpod Providers（通用流模式）
// ============================================================================

/// 通用消息流 Provider
/// 用于监听所有类型的 NAS 消息
///
/// 使用示例:
/// ```dart
/// class MyWidget extends ConsumerWidget {
///   @override
///   Widget build(BuildContext context, WidgetRef ref) {
///     final asyncMsg = ref.watch(nasMsgStreamProvider);
///     return asyncMsg.when(
///       data: (msg) {
///         if (msg is TransferProgressMsg) {
///           return Text('进度: ${msg.progress.toInt()}%');
///         }
///         return Text('消息类型: ${msg.msgType}');
///       },
///       error: (e, _) => Text('错误: $e'),
///       loading: () => Text('等待消息...'),
///     );
///   }
/// }
/// ```
/// 普通 Provider - 无参数，监听所有消息
final nasMsgStreamProvider = StreamProvider<NasMsg>((ref) {
  return NasBridge.nasMsgStream;
});

/// 传输进度流 Provider
/// 用于在 Widget 中监听 NAS 推送的传输进度
///
/// 使用示例:
///
/// 导入 nas_msg_provider.dart
/// ```dart
/// class ProgressWidget extends ConsumerWidget {
///   @override
///   Widget build(BuildContext context, WidgetRef ref) {
///     final asyncMsg = ref.watch(transferProgressStreamProvider);
///     return asyncMsg.when(
///       data: (msg) => Text('进度: ${msg.progress.toInt()}%'),
///       error: (e, _) => Text('错误: $e'),
///       loading: () => Text('等待传输...'),
///     );
///   }
/// }
/// ```
final transferProgressStreamProvider = StreamProvider<TransferProgressMsg>((
  ref,
) {
  // transferProgressStream 是在 NasBridge 中定义的传输进度流
  return NasBridge.transferProgressStream;
});

/// 按 sessionId 过滤的进度 Provider
/// 用于监听特定传输任务的进度
///
/// 使用示例:
/// ```dart
/// final asyncMsg = ref.watch(transferProgressBySessionProvider('task-123'));
/// ```
/// Family Provider - 带参数，可以按参数过滤
final transferProgressBySessionProvider =
    StreamProvider.family<TransferProgressMsg?, String>((ref, sessionId) {
      return NasBridge.transferProgressStream
          .where((msg) => msg.sessionId == sessionId)
          .map((msg) => msg as TransferProgressMsg?);
    });
