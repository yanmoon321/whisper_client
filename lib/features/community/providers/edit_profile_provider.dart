import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/widgets/common/app_avatar.dart';
import '../data/repositories/community_repository.dart';

/// 编辑个人资料状态
class EditProfileState {
  /// 用户名（不可编辑）
  final String? username;

  final String? userPeerId;

  /// 昵称
  final String? nickname;

  /// 头像路径
  final String? avatarPath;

  /// 简介
  final String? intro;

  /// 新选择的头像路径（本地路径）
  final String? newAvatarPath;

  /// 原始昵称（用于比较是否有变化）
  final String? originalNickname;

  /// 原始简介（用于比较是否有变化）
  final String? originalIntro;

  /// 原始头像路径
  final String? originalAvatarPath;

  /// 是否正在加载
  final bool isLoading;

  /// 是否正在保存
  final bool isSaving;

  /// 错误信息
  final String? error;

  const EditProfileState({
    this.username,
    this.userPeerId,
    this.nickname,
    this.avatarPath,
    this.intro,
    this.newAvatarPath,
    this.originalNickname,
    this.originalIntro,
    this.originalAvatarPath,
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  });

  /// 是否有修改
  bool get hasChanges {
    // 检查昵称是否有变化
    if (nickname != originalNickname) return true;
    // 检查简介是否有变化
    if (intro != originalIntro) return true;
    // 检查头像是否有变化
    final currentAvatar = newAvatarPath ?? avatarPath;
    if ((currentAvatar ?? '') != (originalAvatarPath ?? '')) return true;
    return false;
  }

  EditProfileState copyWith({
    String? username,
    String? userPeerId,
    String? nickname,
    String? avatarPath,
    String? intro,
    String? newAvatarPath,
    bool clearNewAvatarPath = false,
    String? originalNickname,
    String? originalIntro,
    String? originalAvatarPath,
    bool? isLoading,
    bool? isSaving,
    String? error,
    bool clearError = false,
  }) {
    return EditProfileState(
      username: username ?? this.username,
      userPeerId: userPeerId ?? this.userPeerId,
      nickname: nickname ?? this.nickname,
      avatarPath: avatarPath ?? this.avatarPath,
      intro: intro ?? this.intro,
      newAvatarPath: clearNewAvatarPath
          ? null
          : (newAvatarPath ?? this.newAvatarPath),
      originalNickname: originalNickname ?? this.originalNickname,
      originalIntro: originalIntro ?? this.originalIntro,
      originalAvatarPath: originalAvatarPath ?? this.originalAvatarPath,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// 编辑个人资料 Provider
final editProfileProvider =
    NotifierProvider<EditProfileNotifier, EditProfileState>(() {
      return EditProfileNotifier();
    });

/// 编辑个人资料状态管理器
class EditProfileNotifier extends Notifier<EditProfileState> {
  String _resolveAvatarPath({
    required String? serverAvatarPath,
    required String? localAvatarPath,
  }) {
    final local = (localAvatarPath ?? '').trim();
    final server = (serverAvatarPath ?? '').trim();

    if (BuiltinAvatars.looksLikeBuiltinKey(local) &&
        !BuiltinAvatars.isBuiltinKey(local)) {
      return '';
    }

    if (BuiltinAvatars.looksLikeBuiltinKey(server) &&
        !BuiltinAvatars.isBuiltinKey(server)) {
      return '';
    }

    if (server.isEmpty) return local;

    if (server == BuiltinAvatars.defaultKey && local.isEmpty) {
      return '';
    }

    return server;
  }

  @override
  EditProfileState build() {
    return const EditProfileState();
  }

  /// 初始化，从 AuthProvider 获取当前用户信息
  Future<void> initialize() async {
    final authState = ref.read(authProvider);
    final username = authState.username;

    if (username == null || username.isEmpty) {
      state = state.copyWith(error: '未找到用户信息');
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 获取用户资料
      final api = ref.read(connectionProvider.notifier).api;
      final repository = CommunityRepository(api);
      final response = await repository.getUserProfile(username: username);

      if (response.success) {
        final resolvedAvatarPath = _resolveAvatarPath(
          serverAvatarPath: authState.avatarPath ?? response.avatarPath,
          localAvatarPath: authState.avatarPath,
        );
        state = state.copyWith(
          username: username,
          userPeerId: response.userPeerId ?? authState.userPeerId,
          nickname: response.nickname ?? username,
          avatarPath: resolvedAvatarPath,
          intro: response.intro,
          originalNickname: response.nickname ?? username,
          originalIntro: response.intro,
          originalAvatarPath: resolvedAvatarPath,
          isLoading: false,
        );
      } else {
        // 即使获取失败，也使用本地已有的信息
        state = state.copyWith(
          username: username,
          userPeerId: authState.userPeerId,
          nickname: authState.nickname ?? username,
          avatarPath: authState.avatarPath,
          intro: authState.intro,
          originalNickname: authState.nickname ?? username,
          originalAvatarPath: authState.avatarPath,
          originalIntro: authState.intro,
          isLoading: false,
        );
      }
    } catch (e) {
      debugPrint('[EditProfileNotifier] 初始化失败: $e');
      // 使用本地信息
      state = state.copyWith(
        username: username,
        userPeerId: authState.userPeerId,
        nickname: authState.nickname ?? username,
        avatarPath: authState.avatarPath,
        intro: authState.intro,
        originalNickname: authState.nickname ?? username,
        originalAvatarPath: authState.avatarPath,
        originalIntro: authState.intro,
        isLoading: false,
      );
    }
  }

  /// 更新昵称
  void updateNickname(String nickname) {
    state = state.copyWith(nickname: nickname);
  }

  /// 更新头像
  void updateAvatar(String avatarPath) {
    final value = avatarPath.trim();
    if (value == (state.originalAvatarPath ?? '')) {
      state = state.copyWith(clearNewAvatarPath: true);
      return;
    }
    state = state.copyWith(newAvatarPath: value);
  }

  /// 更新简介
  void updateIntro(String intro) {
    state = state.copyWith(intro: intro);
  }

  /// 保存资料
  Future<bool> save() async {
    if (!state.hasChanges) return true;

    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final api = ref.read(connectionProvider.notifier).api;
      final repository = CommunityRepository(api);

      // 如果有新头像，先上传头像（本地文件）或直接提交内置 key
      String? newAvatarPath = state.avatarPath;
      if (state.newAvatarPath != null) {
        final value = state.newAvatarPath!.trim();
        if (value.isEmpty) {
          newAvatarPath = '';
        } else if (BuiltinAvatars.isBuiltinKey(value)) {
          newAvatarPath = value;
        }
      }

      // 调用更新接口
      final result = await repository.updateUserProfile(
        username: state.username ?? '',
        avatarPath: newAvatarPath ?? '',
        nickname: state.nickname ?? '',
        intro: state.intro ?? '',
      );

      if (result.success) {
        ref
            .read(authProvider.notifier)
            .updateUserProfileMeta(
              nickname: state.nickname,
              avatarPath: newAvatarPath,
              intro: state.intro,
            );
        // 更新原始值
        state = state.copyWith(
          originalNickname: state.nickname,
          originalIntro: state.intro,
          originalAvatarPath: newAvatarPath,
          avatarPath: newAvatarPath,
          clearNewAvatarPath: true,
          isSaving: false,
        );
        return true;
      } else {
        state = state.copyWith(isSaving: false, error: result.message);
        return false;
      }
    } catch (e) {
      debugPrint('[EditProfileNotifier] 保存失败: $e');
      state = state.copyWith(isSaving: false, error: '保存失败: $e');
      return false;
    }
  }

  /// 重置状态
  void reset() {
    state = const EditProfileState();
  }
}
