import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/providers/auth_provider.dart';
import 'user_management_repository.dart';
import 'mock_user_management_repository.dart';
import 'real_user_management_repository.dart';

/// 是否使用模拟数据的配置
/// 在开发阶段可以设置为 true 使用模拟数据
/// 生产环境应设置为 false 使用真实 API
const bool _useMockData = false;

/// UserManagementRepository Provider
///
/// 根据配置返回模拟数据或真实 API 实现
final userManagementRepositoryProvider = Provider<UserManagementRepository>((
  ref,
) {
  if (_useMockData) {
    return MockUserManagementRepository();
  }

  // 从 connectionProvider 获取 API 实例
  final api = ref.watch(connectionProvider.notifier).api;

  // 从 authProvider 获取当前登录用户信息
  final authState = ref.watch(authProvider);

  return RealUserManagementRepository(
    api: api,
    currentUserId: authState.userId,
    currentUsername: authState.username,
    currentUserRole: authState.role,
  );
});
