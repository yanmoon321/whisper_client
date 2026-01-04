import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/nas/nas_bridge.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/toast/app_toast.dart';

class ConnectNasDialog extends ConsumerStatefulWidget {
  const ConnectNasDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => const ConnectNasDialog(),
    );
  }

  @override
  ConsumerState<ConnectNasDialog> createState() => _ConnectNasDialogState();
}

class _ConnectNasDialogState extends ConsumerState<ConnectNasDialog> {
  late final TextEditingController _hostCtrl;
  late final TextEditingController _addrCtrl;
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    _hostCtrl = TextEditingController(text: NasBridge.defaultNasHttpHost);
    _addrCtrl = TextEditingController(
      text:
          '/ip4/8.138.0.243/tcp/31003/p2p/QmNzongizPKm6yo1R6riwG4tVEsZmZD6hKriBvAMKHMHcs/p2p-circuit/p2p/QmdRtvLUo8FvhwX5mCgzu6e4qXM7cx6uL5Y8vmJpsYq4CE',
    );
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_connecting) return;
    setState(() => _connecting = true);

    try {
      // 从 multiaddr 中提取 PeerID
      // 格式通常为 .../p2p/<PeerID>
      final multiaddr = _addrCtrl.text.trim();
      String? peerId;

      if (multiaddr.contains('/p2p/')) {
        final parts = multiaddr.split('/p2p/');
        if (parts.isNotEmpty) {
          peerId = parts.last.split('/').first;
        }
      } else {
        // 假设用户直接输入了 PeerID
        peerId = multiaddr;
      }

      if (peerId == null || peerId.isEmpty) {
        AppToast.error('无效的 Multiaddr 或 PeerID', context: context);
        return;
      }

      final result = await NasBridge.connectToRelay(peerId);

      if (!mounted) return;

      if (result.success) {
        AppToast.success(result.message, context: context);
        // 3. 通知 ConnectionProvider 更新状态并保存 PeerID
        // 这一步很重要，否则 TransferManager 无法获取 NAS ID
        final connectionNotifier = ref.read(connectionProvider.notifier);
        await connectionNotifier.setNasPeerId(peerId);
        await connectionNotifier.checkConnection();
        debugPrint(
          '[ConnectNasDialog] Manual connect success. Set PeerID: $peerId',
        );

        // 4. 重置 TransferManager (如果在已登录状态)
        // 这一步确保如果我们在 Debug 模式下已经“假装登录”了，
        // 一旦连上 NAS，就立马初始化真实的存储 Box
        // 注意：这里需要 import flutter_riverpod 和 transfer_manager_provider
        // 由于这里是一个单纯的 StatefulWidget，我们可能无法直接拿到 ref。
        // 但是没关系，AuthNotifier 初始化时或下一次 startUpload 也会去拿最新的 PeerID。
        // 不过为了保险，最好是在 startUpload 时再检查一次（TransferManager 已有此逻辑）。

        Navigator.of(context).pop(true);
      } else {
        AppToast.error(result.message, context: context);
      }
    } finally {
      if (mounted) {
        setState(() => _connecting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('连接 NAS'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'API Host (ip:port)',
              ),
              controller: _hostCtrl,
              enabled: !_connecting,
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(
                labelText: 'multiaddr (ws/wss)',
              ),
              controller: _addrCtrl,
              enabled: !_connecting,
              maxLines: 3,
              minLines: 1,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _connecting
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: _connecting ? null : _connect,
          child: _connecting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('连接'),
        ),
      ],
    );
  }
}
