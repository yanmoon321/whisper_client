import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../models/nas_disk_device.dart';
import '../../../home/pages/main_tab_page.dart';
import '../../../../core/services/nas/nas_bridge.dart';
import '../../../../core/providers/connection_provider.dart';

// 组件导入
import '../../../../core/widgets/common/primary_action_button.dart';
import '../../widgets/create_storage/step_progress_bar.dart';
import '../../widgets/create_storage/step_filesystem.dart';
import '../../widgets/create_storage/step_select_disk.dart';
import '../../widgets/create_storage/step_confirm.dart';
import '../../widgets/create_storage/step_result.dart';
import '../../widgets/create_storage/create_folder_card.dart';

/// 创建存储空间向导页面
class CreateStorageWizardPage extends ConsumerStatefulWidget {
  const CreateStorageWizardPage({super.key});

  @override
  ConsumerState<CreateStorageWizardPage> createState() =>
      _CreateStorageWizardPageState();
}

class _CreateStorageWizardPageState
    extends ConsumerState<CreateStorageWizardPage> {
  // 当前步骤 (0-3)
  int _currentStep = 0;

  // 步骤1: 文件系统
  String _selectedFs = 'btrfs';

  // 步骤2: 磁盘
  List<NasDiskDevice> _disks = const [];
  NasDiskDevice? _selectedDisk;
  bool _loadingDisks = true;

  // 步骤3: 确认信息
  final TextEditingController _descController = TextEditingController();
  bool _diskCheck = false;

  // 步骤4: 创建状态
  CreateState _createState = CreateState.idle;
  String _createMessage = '';

  static const _stepTitles = ['选择文件系统', '选择磁盘', '确认信息', '创建中'];

  @override
  void initState() {
    super.initState();
    _loadDisks();
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _loadDisks() async {
    try {
      await NasBridge.ensureInitialized();
      await NasBridge.waitLibp2pReady(timeout: const Duration(seconds: 8));

      final api = ref.read(connectionProvider.notifier).api;
      final res = await api.getDiskDev(devtype: 'all');
      final jb = res.data;

      debugPrint('[CreateStorageWizard] 响应数据类型: ${jb.runtimeType}');
      debugPrint('[CreateStorageWizard] 响应数据: $jb');

      final items = (jb is Map && jb['data'] is List)
          ? (jb['data'] as List)
          : const [];

      debugPrint('[CreateStorageWizard] items 数量: ${items.length}');

      final devices = items
          .map(
            (e) => NasDiskDevice.fromJson((e as Map).cast<String, dynamic>()),
          )
          .toList(growable: false);

      debugPrint('[CreateStorageWizard] devices 数量: ${devices.length}');

      // TODO: 测试完成后恢复 fstype.isEmpty 条件
      // final list = devices.where((e) => e.type == 'disk' && e.fstype.isEmpty).toList();
      final list = devices
          .where((e) => e.type == 'disk')
          .toList(growable: false);

      debugPrint('[CreateStorageWizard] 过滤后 disk 数量: ${list.length}');

      setState(() {
        _disks = list;
        _loadingDisks = false;
      });
    } catch (e) {
      debugPrint('[CreateStorageWizard] 加载磁盘失败: $e');
      setState(() {
        _disks = const [];
        _loadingDisks = false;
      });
    }
  }

  void _onNext() {
    if (_currentStep == 0) {
      setState(() => _currentStep = 1);
    } else if (_currentStep == 1) {
      if (_selectedDisk == null) return;
      setState(() => _currentStep = 2);
    } else if (_currentStep == 2) {
      setState(() => _currentStep = 3);
      _createStorage();
    }
  }

  Future<void> _createStorage() async {
    setState(() {
      _createState = CreateState.creating;
      _createMessage = '';
    });

    try {
      final devpath = '/dev/${_selectedDisk!.name}';
      final data = {
        'devpath': devpath,
        'fstype': _selectedFs,
        'fsmode': 'basic',
        'despinfo': _descController.text.trim(),
      };

      final api = ref.read(connectionProvider.notifier).api;
      final res = await api.post('/createStorage', data: data);

      final body = res.data;
      if (body is Map) {
        final success = body['success'] == true;
        final msg = body['message']?.toString() ?? '';
        setState(() {
          _createState = success ? CreateState.success : CreateState.failed;
          _createMessage = msg.isEmpty ? (success ? '创建完成' : '创建失败') : msg;
        });
      } else {
        final ok = (res.statusCode ?? 0) == 200;
        setState(() {
          _createState = ok ? CreateState.success : CreateState.failed;
          _createMessage = ok ? '创建完成' : '创建失败';
        });
      }
    } catch (e) {
      String msg = '创建失败';
      if (e is DioException) {
        final sc = e.response?.statusCode;
        final data = e.response?.data;
        String serverMsg = '';
        if (data is Map) {
          serverMsg = data['message']?.toString() ?? '';
        } else if (data is String) {
          serverMsg = data;
        }
        msg =
            '错误(${sc ?? '未知'}): ${serverMsg.isNotEmpty ? serverMsg : (e.message ?? e.toString())}';
      } else {
        msg = '创建失败：$e';
      }
      setState(() {
        _createState = CreateState.failed;
        _createMessage = msg;
      });
    }
  }

  void _goCreateFolder() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) =>
            const MainTabPage(initialIndex: 2, openCreateFolderOnStart: true),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: BackButton(
          color: const Color(0xFF1D2129),
          onPressed: () {
            if (_currentStep > 0 && _createState != CreateState.creating) {
              setState(() => _currentStep--);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(
          '创建存储空间',
          style: TextStyle(
            fontSize: 32.sp,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1D2129),
          ),
        ),
      ),
      body: Column(
        children: [
          _buildStepHeader(),
          Expanded(child: _buildStepContent()),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildStepHeader() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _stepTitles[_currentStep],
                  style: TextStyle(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1D2129),
                  ),
                ),
              ),
              Text(
                '${_currentStep + 1}/4',
                style: TextStyle(
                  fontSize: 26.sp,
                  color: const Color(0xFF86909C),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          StepProgressBar(currentStep: _currentStep),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return StepFilesystem(
          selectedFs: _selectedFs,
          onChanged: (fs) => setState(() => _selectedFs = fs),
        );
      case 1:
        return StepSelectDisk(
          disks: _disks,
          selectedDisk: _selectedDisk,
          isLoading: _loadingDisks,
          onChanged: (disk) => setState(() => _selectedDisk = disk),
          onRefresh: _loadDisks,
        );
      case 2:
        return StepConfirm(
          selectedDisk: _selectedDisk,
          fsType: _selectedFs,
          descController: _descController,
          diskCheck: _diskCheck,
          onDiskCheckChanged: (v) => setState(() => _diskCheck = v),
        );
      case 3:
        return StepResult(
          state: _createState,
          message: _createMessage,
          onRetry: _createStorage,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget? _buildBottomBar() {
    // 创建中不显示按钮
    if (_currentStep == 3 && _createState == CreateState.creating) {
      return null;
    }

    // 创建成功显示"创建文件夹"
    if (_currentStep == 3 && _createState == CreateState.success) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(32.w, 16.h, 32.w, 32.h),
          child: CreateFolderCard(onTap: _goCreateFolder),
        ),
      );
    }

    // 创建失败不显示底部按钮
    if (_currentStep == 3 && _createState == CreateState.failed) {
      return null;
    }

    // 步骤2未选择磁盘时禁用按钮
    final bool canProceed = _currentStep != 1 || _selectedDisk != null;
    final String buttonText = _currentStep == 2 ? '确 认 创 建' : '下 一 步';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(60.w, 32.h, 60.w, 32.h),
        child: PrimaryActionButton(
          text: buttonText,
          onPressed: canProceed ? _onNext : null,
        ),
      ),
    );
  }
}
