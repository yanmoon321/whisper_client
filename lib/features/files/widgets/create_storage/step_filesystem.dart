import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'filesystem_card.dart';

/// 步骤1: 选择文件系统
class StepFilesystem extends StatelessWidget {
  final String selectedFs;
  final ValueChanged<String> onChanged;

  const StepFilesystem({
    super.key,
    required this.selectedFs,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Column(
        children: [
          SizedBox(height: 16.h),
          FilesystemCard(
            title: 'Btrfs',
            isSelected: selectedFs == 'btrfs',
            isRecommended: true,
            pros: '支持快照功能，同子卷内复制文件效率高。',
            cons: '在大规模存储和高负载场景下的稳定性较弱。',
            useCase: '适合有备份需求、需灵活快照与版本控制的家庭用户或轻度开发者。',
            onTap: () => onChanged('btrfs'),
          ),
          SizedBox(height: 24.h),
          FilesystemCard(
            title: 'ext4',
            isSelected: selectedFs == 'ext4',
            pros: '成熟度高、稳定性强、兼容性好，对中小文件的读写性能优异。',
            cons: '不支持快照、压缩或数据校验等高级功能。',
            useCase: '适合追求稳定性和兼容性的通用存储场景。',
            onTap: () => onChanged('ext4'),
          ),
        ],
      ),
    );
  }
}
