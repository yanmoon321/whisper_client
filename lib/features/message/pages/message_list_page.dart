import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/widgets/common/imagetext_column.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common/add_card.dart';
import '../../../core/widgets/common/app_bar_icon_button.dart';

/// 消息实体模型（仅包含页面渲染必要字段）
class MessageItem {
  final String id; // 唯一ID
  final String name; // 昵称
  final String lastMessage; // 最后一条消息文案
  final DateTime time; // 时间
  final int unread; // 未读数量（0表示无角标）
  final String? avatarAsset; // 图片资源/URL

  const MessageItem({
    required this.id,
    required this.name,
    required this.lastMessage,
    required this.time,
    this.unread = 0,
    this.avatarAsset = "assets/images/message/avatar.png",
  });
}

// 新增：故事头像数据模型
class StoryItem {
  final String id;
  final String name;
  final String? avatarAsset; // 图片资源/URL

  const StoryItem({
    required this.id,
    required this.name,
    this.avatarAsset = "assets/images/message/avatar.png",
  });
}

/// 控制器：管理消息列表状态，UI通过 AnimatedBuilder 监听
class MessageListController extends ChangeNotifier {
  final List<MessageItem> _messages;
  List<MessageItem> get messages => _messages;
  bool get isEmpty => _messages.isEmpty;

  MessageListController({List<MessageItem>? initial})
    : _messages = initial ?? <MessageItem>[];

  void setMessages(List<MessageItem> list) {
    _messages
      ..clear()
      ..addAll(list);
    notifyListeners();
  }

  void clear() {
    _messages.clear();
    notifyListeners();
  }
}

/// 页面常量：固定高度以优化滚动性能
const double _kItemHeight = 144.0;
const double _kAvatarSize = 100.0;
const double _kHPadding = 30.0;
const double _kGap = 30.0;
const double _kStoriesItemSize = 120.0;
const double _kStoriesSpacing = 48.0;

class MessageListPage extends StatefulWidget {
  const MessageListPage({super.key});

  @override
  State<MessageListPage> createState() => _MessageListPageState();
}

class _MessageListPageState extends State<MessageListPage> {
  late final MessageListController _controller;
  late final List<StoryItem> _stories;

  @override
  void initState() {
    super.initState();
    _controller = MessageListController();
    _controller.setMessages(_mockMessages);
    _stories = _mockStories;
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      extendBody: true,
      appBar: AppBar(
        title: Text(
          '消息',
          style: TextStyle(fontSize: 48.sp, fontWeight: FontWeight.w600),
        ),
        elevation: 0,
        actions: [
          AppBarActions(
            items: [
              AppBarActionItem(
                svgAsset: "assets/icons/search_icon.svg",
                onTap: () {},
              ),
              AppBarActionItem(
                svgAsset: "assets/icons/add_circle_icon.svg",
                onTap: () {
                  showAddActionMenu(
                    context,
                    items: [
                      AddMenuItem(
                        icon: Icons.qr_code_scanner,
                        label: '扫一扫',
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('上传功能待接入')),
                          );
                        },
                      ),
                      AddMenuItem(
                        icon: Icons.person_add_alt_1,
                        label: '添加联系人',
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('请在"文件"页创建文件夹')),
                          );
                        },
                      ),
                      AddMenuItem(
                        icon: Icons.qr_code_2,
                        label: '二维码',
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('请在"文件"页创建文件夹')),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
              AppBarActionItem(
                svgAsset: "assets/icons/contacts_icon.svg",
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            if (_controller.isEmpty) {
              return const _EmptyState();
            }
            return Column(
              children: [
                _StoriesBar(items: _stories),
                Expanded(
                  child: _MessageListView(messages: _controller.messages),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 空状态
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ImageTextColumn(
        imagePath: 'assets/icons/ellipsis_icon.svg',
        text: '还没聊过天',
        textColor: AppColors.of(context)?.hintText,
      ),
    );
  }
}

/// 顶部横向头像区
class _StoriesBar extends StatelessWidget {
  final List<StoryItem> items;
  const _StoriesBar({required this.items});

  @override
  Widget build(BuildContext context) {
    final int count = items.length;
    return SizedBox(
      height: (_kStoriesItemSize + 70).h,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: _kHPadding.w, vertical: 10.h),
        scrollDirection: Axis.horizontal,
        itemCount: count,
        separatorBuilder: (_, __) => SizedBox(width: _kStoriesSpacing.w),
        itemBuilder: (context, index) => _StoryAvatar(item: items[index]),
      ),
    );
  }
}

class _StoryAvatar extends StatelessWidget {
  final StoryItem item;
  const _StoryAvatar({required this.item});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kStoriesItemSize.r,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: (_kStoriesItemSize / 2).r,
            backgroundColor: const Color(0xFFE9EEF2),
            child: Image.asset(item.avatarAsset!),
          ),
          Text(
            item.name.length > 4
                ? '${item.name.substring(0, 4)}...'
                : item.name,
            style: TextStyle(
              fontSize: 28.sp,
              color: AppColors.of(context)?.explainTextColor ?? Colors.black54,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// 消息列表
class _MessageListView extends StatelessWidget {
  final List<MessageItem> messages;
  const _MessageListView({required this.messages});

  @override
  Widget build(BuildContext context) {
    const double bottomBarHeight = 150.0;
    return ListView.builder(
      padding: EdgeInsets.only(bottom: bottomBarHeight.h),
      itemCount: messages.length,
      itemExtent: _kItemHeight.h,
      cacheExtent: _kItemHeight.h * 10,
      itemBuilder: (context, index) => _MessageTile(item: messages[index]),
    );
  }
}

/// 单条消息项
class _MessageTile extends StatelessWidget {
  final MessageItem item;
  const _MessageTile({required this.item});

  String _formatTime(DateTime t) {
    final now = DateTime.now();
    final isToday =
        t.year == now.year && t.month == now.month && t.day == now.day;
    if (isToday) {
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(t.hour)}:${two(t.minute)}';
    }
    return '${t.year}/${t.month.toString().padLeft(2, '0')}/${t.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final int unread = item.unread;
    final bool hasUnread = unread > 0;
    final String unreadText = unread > 99 ? '99+' : '$unread';

    return InkWell(
      onTap: () {},
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: _kHPadding.w),
        child: Row(
          children: [
            CircleAvatar(
              radius: (_kAvatarSize / 2).r,
              backgroundColor: const Color(0xFFE9EEF2),
              child: Image.asset(item.avatarAsset!),
            ),
            SizedBox(width: _kGap.w),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    item.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 28.sp,
                      color: AppColors.of(context)?.explainTextColor,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 143.w,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (hasUnread)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53935),
                        borderRadius: BorderRadius.circular(44.r),
                      ),
                      child: Text(
                        unreadText,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    SizedBox(height: 18.h),
                  SizedBox(height: 6.h),
                  Text(
                    _formatTime(item.time),
                    style: TextStyle(
                      fontSize: 20.sp,
                      color: AppColors.of(context)?.defaultTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 示例数据
final List<MessageItem> _mockMessages = <MessageItem>[
  MessageItem(
    id: '1',
    name: '流浪',
    lastMessage: '你好呀？好久不见',
    time: DateTime(2025, 3, 4, 11, 3),
    unread: 99,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '2',
    name: '乐器毕业班',
    lastMessage: '有人还在社区里留言，我这里没看见',
    time: DateTime(2025, 3, 4, 12, 34),
    unread: 2,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '3',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '4',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '5',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '6',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '7',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '8',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '9',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
  MessageItem(
    id: '10',
    name: '走走',
    lastMessage: '好的收到，这个店已经关门了',
    time: DateTime(2025, 3, 4, 13, 20),
    unread: 0,
    avatarAsset: "assets/images/message/avatar.png",
  ),
];

final List<StoryItem> _mockStories = <StoryItem>[
  StoryItem(
    id: 's1',
    name: '九九八十一',
    avatarAsset: "assets/images/message/avatar.png",
  ),
  StoryItem(
    id: 's2',
    name: '流浪',
    avatarAsset: "assets/images/message/avatar.png",
  ),
  StoryItem(
    id: 's3',
    name: '乐器毕业班',
    avatarAsset: "assets/images/message/avatar.png",
  ),
  StoryItem(
    id: 's4',
    name: '走走',
    avatarAsset: "assets/images/message/avatar.png",
  ),
  StoryItem(
    id: 's5',
    name: '摄影志',
    avatarAsset: "assets/images/message/avatar.png",
  ),
  StoryItem(
    id: 's6',
    name: '编程群',
    avatarAsset: "assets/images/message/avatar.png",
  ),
  StoryItem(
    id: 's7',
    name: '旅行计划',
    avatarAsset: "assets/images/message/avatar.png",
  ),
  StoryItem(
    id: 's8',
    name: '美食队',
    avatarAsset: "assets/images/message/avatar.png",
  ),
];
