// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'file_browser_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FileBrowserState {

/// 当前目录的文件节点列表
 List<FileNode> get nodes;/// 是否正在加载
 bool get isLoading;/// 是否处于选择模式
 bool get isSelectionMode;/// 已选中的节点 ID 集合
 Set<int> get selectedIds;/// 是否为网格视图模式
 bool get isGridMode;/// 当前路径
 String get currentPath;/// 当前父节点 ID（用于获取子节点）
 int get currentParentId;/// 错误信息
 String? get errorMessage;/// 排序配置
 SortConfig get sortConfig;
/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FileBrowserStateCopyWith<FileBrowserState> get copyWith => _$FileBrowserStateCopyWithImpl<FileBrowserState>(this as FileBrowserState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FileBrowserState&&const DeepCollectionEquality().equals(other.nodes, nodes)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isSelectionMode, isSelectionMode) || other.isSelectionMode == isSelectionMode)&&const DeepCollectionEquality().equals(other.selectedIds, selectedIds)&&(identical(other.isGridMode, isGridMode) || other.isGridMode == isGridMode)&&(identical(other.currentPath, currentPath) || other.currentPath == currentPath)&&(identical(other.currentParentId, currentParentId) || other.currentParentId == currentParentId)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.sortConfig, sortConfig) || other.sortConfig == sortConfig));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(nodes),isLoading,isSelectionMode,const DeepCollectionEquality().hash(selectedIds),isGridMode,currentPath,currentParentId,errorMessage,sortConfig);

@override
String toString() {
  return 'FileBrowserState(nodes: $nodes, isLoading: $isLoading, isSelectionMode: $isSelectionMode, selectedIds: $selectedIds, isGridMode: $isGridMode, currentPath: $currentPath, currentParentId: $currentParentId, errorMessage: $errorMessage, sortConfig: $sortConfig)';
}


}

/// @nodoc
abstract mixin class $FileBrowserStateCopyWith<$Res>  {
  factory $FileBrowserStateCopyWith(FileBrowserState value, $Res Function(FileBrowserState) _then) = _$FileBrowserStateCopyWithImpl;
@useResult
$Res call({
 List<FileNode> nodes, bool isLoading, bool isSelectionMode, Set<int> selectedIds, bool isGridMode, String currentPath, int currentParentId, String? errorMessage, SortConfig sortConfig
});




}
/// @nodoc
class _$FileBrowserStateCopyWithImpl<$Res>
    implements $FileBrowserStateCopyWith<$Res> {
  _$FileBrowserStateCopyWithImpl(this._self, this._then);

  final FileBrowserState _self;
  final $Res Function(FileBrowserState) _then;

/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? nodes = null,Object? isLoading = null,Object? isSelectionMode = null,Object? selectedIds = null,Object? isGridMode = null,Object? currentPath = null,Object? currentParentId = null,Object? errorMessage = freezed,Object? sortConfig = null,}) {
  return _then(_self.copyWith(
nodes: null == nodes ? _self.nodes : nodes // ignore: cast_nullable_to_non_nullable
as List<FileNode>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isSelectionMode: null == isSelectionMode ? _self.isSelectionMode : isSelectionMode // ignore: cast_nullable_to_non_nullable
as bool,selectedIds: null == selectedIds ? _self.selectedIds : selectedIds // ignore: cast_nullable_to_non_nullable
as Set<int>,isGridMode: null == isGridMode ? _self.isGridMode : isGridMode // ignore: cast_nullable_to_non_nullable
as bool,currentPath: null == currentPath ? _self.currentPath : currentPath // ignore: cast_nullable_to_non_nullable
as String,currentParentId: null == currentParentId ? _self.currentParentId : currentParentId // ignore: cast_nullable_to_non_nullable
as int,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,sortConfig: null == sortConfig ? _self.sortConfig : sortConfig // ignore: cast_nullable_to_non_nullable
as SortConfig,
  ));
}

}


/// Adds pattern-matching-related methods to [FileBrowserState].
extension FileBrowserStatePatterns on FileBrowserState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FileBrowserState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FileBrowserState value)  $default,){
final _that = this;
switch (_that) {
case _FileBrowserState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FileBrowserState value)?  $default,){
final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<FileNode> nodes,  bool isLoading,  bool isSelectionMode,  Set<int> selectedIds,  bool isGridMode,  String currentPath,  int currentParentId,  String? errorMessage,  SortConfig sortConfig)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
return $default(_that.nodes,_that.isLoading,_that.isSelectionMode,_that.selectedIds,_that.isGridMode,_that.currentPath,_that.currentParentId,_that.errorMessage,_that.sortConfig);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<FileNode> nodes,  bool isLoading,  bool isSelectionMode,  Set<int> selectedIds,  bool isGridMode,  String currentPath,  int currentParentId,  String? errorMessage,  SortConfig sortConfig)  $default,) {final _that = this;
switch (_that) {
case _FileBrowserState():
return $default(_that.nodes,_that.isLoading,_that.isSelectionMode,_that.selectedIds,_that.isGridMode,_that.currentPath,_that.currentParentId,_that.errorMessage,_that.sortConfig);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<FileNode> nodes,  bool isLoading,  bool isSelectionMode,  Set<int> selectedIds,  bool isGridMode,  String currentPath,  int currentParentId,  String? errorMessage,  SortConfig sortConfig)?  $default,) {final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
return $default(_that.nodes,_that.isLoading,_that.isSelectionMode,_that.selectedIds,_that.isGridMode,_that.currentPath,_that.currentParentId,_that.errorMessage,_that.sortConfig);case _:
  return null;

}
}

}

/// @nodoc


class _FileBrowserState implements FileBrowserState {
  const _FileBrowserState({final  List<FileNode> nodes = const [], this.isLoading = true, this.isSelectionMode = false, final  Set<int> selectedIds = const {}, this.isGridMode = true, this.currentPath = '/', this.currentParentId = 0, this.errorMessage, this.sortConfig = const SortConfig()}): _nodes = nodes,_selectedIds = selectedIds;
  

/// 当前目录的文件节点列表
 final  List<FileNode> _nodes;
/// 当前目录的文件节点列表
@override@JsonKey() List<FileNode> get nodes {
  if (_nodes is EqualUnmodifiableListView) return _nodes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_nodes);
}

/// 是否正在加载
@override@JsonKey() final  bool isLoading;
/// 是否处于选择模式
@override@JsonKey() final  bool isSelectionMode;
/// 已选中的节点 ID 集合
 final  Set<int> _selectedIds;
/// 已选中的节点 ID 集合
@override@JsonKey() Set<int> get selectedIds {
  if (_selectedIds is EqualUnmodifiableSetView) return _selectedIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_selectedIds);
}

/// 是否为网格视图模式
@override@JsonKey() final  bool isGridMode;
/// 当前路径
@override@JsonKey() final  String currentPath;
/// 当前父节点 ID（用于获取子节点）
@override@JsonKey() final  int currentParentId;
/// 错误信息
@override final  String? errorMessage;
/// 排序配置
@override@JsonKey() final  SortConfig sortConfig;

/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FileBrowserStateCopyWith<_FileBrowserState> get copyWith => __$FileBrowserStateCopyWithImpl<_FileBrowserState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FileBrowserState&&const DeepCollectionEquality().equals(other._nodes, _nodes)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isSelectionMode, isSelectionMode) || other.isSelectionMode == isSelectionMode)&&const DeepCollectionEquality().equals(other._selectedIds, _selectedIds)&&(identical(other.isGridMode, isGridMode) || other.isGridMode == isGridMode)&&(identical(other.currentPath, currentPath) || other.currentPath == currentPath)&&(identical(other.currentParentId, currentParentId) || other.currentParentId == currentParentId)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.sortConfig, sortConfig) || other.sortConfig == sortConfig));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_nodes),isLoading,isSelectionMode,const DeepCollectionEquality().hash(_selectedIds),isGridMode,currentPath,currentParentId,errorMessage,sortConfig);

@override
String toString() {
  return 'FileBrowserState(nodes: $nodes, isLoading: $isLoading, isSelectionMode: $isSelectionMode, selectedIds: $selectedIds, isGridMode: $isGridMode, currentPath: $currentPath, currentParentId: $currentParentId, errorMessage: $errorMessage, sortConfig: $sortConfig)';
}


}

/// @nodoc
abstract mixin class _$FileBrowserStateCopyWith<$Res> implements $FileBrowserStateCopyWith<$Res> {
  factory _$FileBrowserStateCopyWith(_FileBrowserState value, $Res Function(_FileBrowserState) _then) = __$FileBrowserStateCopyWithImpl;
@override @useResult
$Res call({
 List<FileNode> nodes, bool isLoading, bool isSelectionMode, Set<int> selectedIds, bool isGridMode, String currentPath, int currentParentId, String? errorMessage, SortConfig sortConfig
});




}
/// @nodoc
class __$FileBrowserStateCopyWithImpl<$Res>
    implements _$FileBrowserStateCopyWith<$Res> {
  __$FileBrowserStateCopyWithImpl(this._self, this._then);

  final _FileBrowserState _self;
  final $Res Function(_FileBrowserState) _then;

/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? nodes = null,Object? isLoading = null,Object? isSelectionMode = null,Object? selectedIds = null,Object? isGridMode = null,Object? currentPath = null,Object? currentParentId = null,Object? errorMessage = freezed,Object? sortConfig = null,}) {
  return _then(_FileBrowserState(
nodes: null == nodes ? _self._nodes : nodes // ignore: cast_nullable_to_non_nullable
as List<FileNode>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isSelectionMode: null == isSelectionMode ? _self.isSelectionMode : isSelectionMode // ignore: cast_nullable_to_non_nullable
as bool,selectedIds: null == selectedIds ? _self._selectedIds : selectedIds // ignore: cast_nullable_to_non_nullable
as Set<int>,isGridMode: null == isGridMode ? _self.isGridMode : isGridMode // ignore: cast_nullable_to_non_nullable
as bool,currentPath: null == currentPath ? _self.currentPath : currentPath // ignore: cast_nullable_to_non_nullable
as String,currentParentId: null == currentParentId ? _self.currentParentId : currentParentId // ignore: cast_nullable_to_non_nullable
as int,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,sortConfig: null == sortConfig ? _self.sortConfig : sortConfig // ignore: cast_nullable_to_non_nullable
as SortConfig,
  ));
}


}

// dart format on
