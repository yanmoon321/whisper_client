import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/friend.dart';

/// 好友选择弹窗
///
/// 满足需求:
/// - 8.2.1: 显示好友列表
/// - 8.2.4: 支持多选
/// - 8.2.5: 显示已选数量
/// - 8.2.7: 确认按钮
/// - 8.2.9: 使用mock数据
class FriendSelectorDialog extends StatefulWidget {
  /// 已选择的好友ID列表
  final List<String> selectedFriendIds;

  const FriendSelectorDialog({super.key, this.selectedFriendIds = const []});

  /// 显示好友选择弹窗
  /// 返回选中的好友ID列表，取消返回null
  static Future<List<String>?> show(
    BuildContext context, {
    List<String> selectedFriendIds = const [],
  }) {
    return showModalBottomSheet<List<String>>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) =>
          FriendSelectorDialog(selectedFriendIds: selectedFriendIds),
    );
  }

  @override
  State<FriendSelectorDialog> createState() => _FriendSelectorDialogState();
}

class _FriendSelectorDialogState extends State<FriendSelectorDialog> {
  late List<String> _selectedIds;
  late List<Friend> _friends;

  @override
  void initState() {
    super.initState();
    _selectedIds = List.from(widget.selectedFriendIds);
    // 使用mock数据
    _friends = Friend.getMockFriends();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.7,
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: Column(
        children: [
          // 拖动指示器
          _buildDragHandle(appColors),
          // 标题栏
          _buildHeader(appColors),
          // 好友列表
          Expanded(child: _buildFriendList(appColors)),
          // 底部确认栏
          _buildBottomBar(appColors),
        ],
      ),
    );
  }

  /// 构建拖动指示器
  Widget _buildDragHandle(AppColors? appColors) {
    return Container(
      margin: EdgeInsets.only(top: 24.h),
      width: 80.w,
      height: 8.h,
      decoration: BoxDecoration(
        color: appColors?.dividerColor ?? Colors.grey[300],
        borderRadius: BorderRadius.circular(4.r),
      ),
    );
  }

  /// 构建标题栏
  Widget _buildHeader(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
      child: Row(
        children: [
          // 关闭按钮
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(Icons.close, size: 48.r, color: appColors?.iconColor),
          ),
          SizedBox(width: 32.w),
          // 标题
          Expanded(
            child: Text(
              '选择好友',
              style: TextStyle(
                fontSize: 36.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor,
              ),
            ),
          ),
          // 已选数量
          if (_selectedIds.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: appColors?.primaryBlue ?? Colors.blue,
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: Text(
                '已选 ${_selectedIds.length}',
                style: TextStyle(
                  fontSize: 24.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 构建好友列表
  Widget _buildFriendList(AppColors? appColors) {
    if (_friends.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 96.r, color: appColors?.hintText),
            SizedBox(height: 32.h),
            Text(
              '暂无好友',
              style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      itemCount: _friends.length,
      separatorBuilder: (context, index) =>
          Divider(height: 1, color: appColors?.dividerColor, indent: 112.w),
      itemBuilder: (context, index) {
        final friend = _friends[index];
        final isSelected = _selectedIds.contains(friend.id);
        return _buildFriendItem(appColors, friend, isSelected);
      },
    );
  }

  /// 构建好友项
  Widget _buildFriendItem(
    AppColors? appColors,
    Friend friend,
    bool isSelected,
  ) {
    return InkWell(
      onTap: () => _toggleSelection(friend.id),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        child: Row(
          children: [
            // 头像
            _buildAvatar(friend, appColors),
            SizedBox(width: 24.w),
            // 用户名
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.name,
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.w500,
                      color: appColors?.defaultTextColor,
                    ),
                  ),
                  // 显示 peerId 的简短版本（用于调试/确认）
                  Text(
                    'ID: ${friend.peerId.length > 10 ? '${friend.peerId.substring(0, 10)}...' : friend.peerId}',
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: appColors?.explainTextColor,
                    ),
                  ),
                ],
              ),
            ),
            // 选择框
            _buildCheckbox(appColors, isSelected),
          ],
        ),
      ),
    );
  }

  /// 构建头像
  Widget _buildAvatar(Friend friend, AppColors? appColors) {
    return Container(
      width: 88.r,
      height: 88.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: appColors?.cardBackground ?? Colors.grey[100],
      ),
      child: ClipOval(
        child: friend.avatar.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: friend.avatar,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    _buildAvatarPlaceholder(friend.name, appColors),
                errorWidget: (context, url, error) =>
                    _buildAvatarPlaceholder(friend.name, appColors),
              )
            : _buildAvatarPlaceholder(friend.name, appColors),
      ),
    );
  }

  /// 构建头像占位符
  Widget _buildAvatarPlaceholder(String name, AppColors? appColors) {
    return Container(
      color: appColors?.primaryBlue?.withValues(alpha: 0.1) ?? Colors.blue[50],
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.primaryBlue ?? Colors.blue,
          ),
        ),
      ),
    );
  }

  /// 构建选择框
  Widget _buildCheckbox(AppColors? appColors, bool isSelected) {
    return Container(
      width: 48.r,
      height: 48.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected
            ? (appColors?.primaryBlue ?? Colors.blue)
            : Colors.transparent,
        border: Border.all(
          color: isSelected
              ? (appColors?.primaryBlue ?? Colors.blue)
              : (appColors?.dividerColor ?? Colors.grey[300]!),
          width: 4,
        ),
      ),
      child: isSelected
          ? Icon(Icons.check, size: 32.r, color: Colors.white)
          : null,
    );
  }

  /// 构建底部确认栏
  Widget _buildBottomBar(AppColors? appColors) {
    return Container(
      padding: EdgeInsets.only(
        left: 32.w,
        right: 32.w,
        top: 24.h,
        bottom: MediaQuery.of(context).padding.bottom + 24.h,
      ),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        border: Border(
          top: BorderSide(color: appColors?.dividerColor ?? Colors.grey[200]!),
        ),
      ),
      child: Row(
        children: [
          // 全选/取消全选按钮
          TextButton(
            onPressed: _toggleSelectAll,
            child: Text(
              _selectedIds.length == _friends.length ? '取消全选' : '全选',
              style: TextStyle(fontSize: 28.sp, color: appColors?.primaryBlue),
            ),
          ),
          const Spacer(),
          // 确认按钮
          ElevatedButton(
            onPressed: _selectedIds.isEmpty ? null : _confirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: appColors?.primaryBlue,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 64.w, vertical: 24.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
            child: Text(
              _selectedIds.isEmpty ? '确认' : '确认 (${_selectedIds.length})',
              style: TextStyle(fontSize: 32.sp),
            ),
          ),
        ],
      ),
    );
  }

  /// 切换选择状态
  void _toggleSelection(String friendId) {
    setState(() {
      if (_selectedIds.contains(friendId)) {
        _selectedIds.remove(friendId);
      } else {
        _selectedIds.add(friendId);
      }
    });
  }

  /// 切换全选状态
  void _toggleSelectAll() {
    setState(() {
      if (_selectedIds.length == _friends.length) {
        _selectedIds.clear();
      } else {
        _selectedIds = _friends.map((f) => f.id).toList();
      }
    });
  }

  /// 确认选择
  void _confirm() {
    Navigator.pop(context, _selectedIds);
  }
}
