import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/location/location_service.dart';
import '../../models/post.dart';

/// 帖子标题组件
class PostTitle extends StatelessWidget {
  final String title;

  const PostTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 40.sp,
          fontWeight: FontWeight.bold,
          color: appColors?.defaultTextColor,
          height: 1.4,
        ),
      ),
    );
  }
}

/// 帖子正文内容组件
class PostContent extends StatelessWidget {
  final String content;

  const PostContent({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) return const SizedBox.shrink();

    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Text(
        content,
        style: TextStyle(
          fontSize: 30.sp,
          color: appColors?.defaultTextColor,
          height: 1.7,
        ),
      ),
    );
  }
}

/// 帖子话题标签组件
class PostTags extends StatelessWidget {
  final List<String> tags;
  final ValueChanged<String>? onTagTap;

  const PostTags({super.key, required this.tags, this.onTagTap});

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();

    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Wrap(
        spacing: 16.w,
        runSpacing: 16.h,
        children: tags.map((tag) {
          return GestureDetector(
            onTap: () => onTagTap?.call(tag),
            child: Text(
              '#$tag',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 帖子发布信息组件（日期+位置+距离）
class PostPublishInfo extends StatefulWidget {
  final DateTime createdAt;
  final String? location;

  const PostPublishInfo({super.key, required this.createdAt, this.location});

  @override
  State<PostPublishInfo> createState() => _PostPublishInfoState();
}

class _PostPublishInfoState extends State<PostPublishInfo> {
  /// 当前用户位置
  Position? _currentPosition;

  /// 是否正在获取位置
  bool _isLoadingPosition = false;

  @override
  void initState() {
    super.initState();
    debugPrint('[PostPublishInfo] location: ${widget.location}');
    // 如果帖子有位置信息，尝试获取当前位置来计算距离
    if (widget.location != null && widget.location!.isNotEmpty) {
      final postLocation = LocationInfo.fromJsonString(widget.location);
      debugPrint(
        '[PostPublishInfo] 解析结果: name=${postLocation?.name}, lat=${postLocation?.latitude}, lon=${postLocation?.longitude}',
      );
      _getCurrentPosition();
    }
  }

  /// 获取当前位置
  Future<void> _getCurrentPosition() async {
    // 检查帖子位置是否有坐标
    final postLocation = LocationInfo.fromJsonString(widget.location);
    if (postLocation == null || !postLocation.hasCoordinates) {
      return; // 帖子没有坐标，不需要获取当前位置
    }

    setState(() => _isLoadingPosition = true);

    try {
      // 检查权限（不请求，只检查）
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return; // 没有权限，不显示距离
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low, // 低精度即可，省电
          timeLimit: Duration(seconds: 5),
        ),
      );

      if (mounted) {
        setState(() => _currentPosition = position);
      }
    } catch (e) {
      debugPrint('[PostPublishInfo] 获取位置失败: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingPosition = false);
      }
    }
  }

  /// 计算并格式化距离
  String? _formatDistance(LocationInfo postLocation) {
    if (_currentPosition == null || !postLocation.hasCoordinates) {
      return null;
    }

    final meters = Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      postLocation.latitude!,
      postLocation.longitude!,
    );

    if (meters < 100) {
      return '附近';
    } else if (meters < 1000) {
      return '${meters.toInt()}m';
    } else if (meters < 10000) {
      return '${(meters / 1000).toStringAsFixed(1)}km';
    } else {
      return '${(meters / 1000).toInt()}km';
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final dateStr = _formatDateTime(widget.createdAt);

    // 解析位置信息
    final postLocation = LocationInfo.fromJsonString(widget.location);
    final locationName = postLocation?.name;
    final distance = postLocation != null
        ? _formatDistance(postLocation)
        : null;

    // 构建位置显示文本
    String? locationText;
    if (locationName != null && locationName.isNotEmpty) {
      if (distance != null) {
        locationText = '$locationName · $distance';
      } else if (_isLoadingPosition && postLocation!.hasCoordinates) {
        locationText = '$locationName · ...';
      } else {
        locationText = locationName;
      }
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Text(
        locationText != null ? '$dateStr    $locationText' : dateStr,
        style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    // 格式：2025年4月13日 04:28:22
    return '${date.year}年${date.month}月${date.day}日 '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}:'
        '${date.second.toString().padLeft(2, '0')}';
  }
}

/// 帖子积分显示组件
class PostPoints extends StatelessWidget {
  final int points;

  const PostPoints({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points <= 0) return const SizedBox.shrink();

    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Row(
        children: [
          Icon(Icons.diamond_outlined, color: Colors.amber, size: 40.sp),
          SizedBox(width: 12.w),
          Text(
            '$points',
            style: TextStyle(
              color: Colors.amber,
              fontSize: 36.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(width: 16.w),
          Text(
            '积分',
            style: TextStyle(color: appColors?.hintText, fontSize: 28.sp),
          ),
        ],
      ),
    );
  }
}

/// 帖子内容区组件（组合所有子组件）
/// 显示标题、积分、描述文本、话题标签、发布日期/时间/地区
/// 满足需求 14.1, 14.2, 14.3, 14.4, 14.5, 14.6
///
/// 注意：此组件已拆分为多个独立组件，可在 post_detail_page.dart 中
/// 按设计图顺序自由组合：
/// - PostTitle: 标题
/// - PostContent: 正文
/// - PostTags: 话题标签
/// - PostPublishInfo: 发布信息（日期+位置）
/// - PostPoints: 积分显示
class PostContentSection extends StatelessWidget {
  /// 帖子数据
  final Post post;

  /// 点击话题标签回调
  final ValueChanged<String>? onTagTap;

  const PostContentSection({super.key, required this.post, this.onTagTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 24.h),
        // 标题
        PostTitle(title: post.title),
        SizedBox(height: 16.h),
        // 正文内容
        if (post.content.isNotEmpty) ...[
          PostContent(content: post.content),
          SizedBox(height: 24.h),
        ],
      ],
    );
  }
}
