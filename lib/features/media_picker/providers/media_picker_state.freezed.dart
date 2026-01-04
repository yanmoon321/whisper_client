// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'media_picker_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MediaPickerState {

/// 相册列表
 List<Album> get albums;/// 当前选中的相册（null 表示 "全部"）
 Album? get currentAlbum;/// 按日期分组的媒体资源
 List<DateGroup> get dateGroups;/// 已选中的资源 ID 集合
 Set<String> get selectedIds;/// 是否正在加载
 bool get isLoading;/// 错误信息
 String? get error;
/// Create a copy of MediaPickerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MediaPickerStateCopyWith<MediaPickerState> get copyWith => _$MediaPickerStateCopyWithImpl<MediaPickerState>(this as MediaPickerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MediaPickerState&&const DeepCollectionEquality().equals(other.albums, albums)&&(identical(other.currentAlbum, currentAlbum) || other.currentAlbum == currentAlbum)&&const DeepCollectionEquality().equals(other.dateGroups, dateGroups)&&const DeepCollectionEquality().equals(other.selectedIds, selectedIds)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(albums),currentAlbum,const DeepCollectionEquality().hash(dateGroups),const DeepCollectionEquality().hash(selectedIds),isLoading,error);

@override
String toString() {
  return 'MediaPickerState(albums: $albums, currentAlbum: $currentAlbum, dateGroups: $dateGroups, selectedIds: $selectedIds, isLoading: $isLoading, error: $error)';
}


}

/// @nodoc
abstract mixin class $MediaPickerStateCopyWith<$Res>  {
  factory $MediaPickerStateCopyWith(MediaPickerState value, $Res Function(MediaPickerState) _then) = _$MediaPickerStateCopyWithImpl;
@useResult
$Res call({
 List<Album> albums, Album? currentAlbum, List<DateGroup> dateGroups, Set<String> selectedIds, bool isLoading, String? error
});


$AlbumCopyWith<$Res>? get currentAlbum;

}
/// @nodoc
class _$MediaPickerStateCopyWithImpl<$Res>
    implements $MediaPickerStateCopyWith<$Res> {
  _$MediaPickerStateCopyWithImpl(this._self, this._then);

  final MediaPickerState _self;
  final $Res Function(MediaPickerState) _then;

/// Create a copy of MediaPickerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? albums = null,Object? currentAlbum = freezed,Object? dateGroups = null,Object? selectedIds = null,Object? isLoading = null,Object? error = freezed,}) {
  return _then(_self.copyWith(
albums: null == albums ? _self.albums : albums // ignore: cast_nullable_to_non_nullable
as List<Album>,currentAlbum: freezed == currentAlbum ? _self.currentAlbum : currentAlbum // ignore: cast_nullable_to_non_nullable
as Album?,dateGroups: null == dateGroups ? _self.dateGroups : dateGroups // ignore: cast_nullable_to_non_nullable
as List<DateGroup>,selectedIds: null == selectedIds ? _self.selectedIds : selectedIds // ignore: cast_nullable_to_non_nullable
as Set<String>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of MediaPickerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AlbumCopyWith<$Res>? get currentAlbum {
    if (_self.currentAlbum == null) {
    return null;
  }

  return $AlbumCopyWith<$Res>(_self.currentAlbum!, (value) {
    return _then(_self.copyWith(currentAlbum: value));
  });
}
}


/// Adds pattern-matching-related methods to [MediaPickerState].
extension MediaPickerStatePatterns on MediaPickerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MediaPickerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MediaPickerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MediaPickerState value)  $default,){
final _that = this;
switch (_that) {
case _MediaPickerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MediaPickerState value)?  $default,){
final _that = this;
switch (_that) {
case _MediaPickerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Album> albums,  Album? currentAlbum,  List<DateGroup> dateGroups,  Set<String> selectedIds,  bool isLoading,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MediaPickerState() when $default != null:
return $default(_that.albums,_that.currentAlbum,_that.dateGroups,_that.selectedIds,_that.isLoading,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Album> albums,  Album? currentAlbum,  List<DateGroup> dateGroups,  Set<String> selectedIds,  bool isLoading,  String? error)  $default,) {final _that = this;
switch (_that) {
case _MediaPickerState():
return $default(_that.albums,_that.currentAlbum,_that.dateGroups,_that.selectedIds,_that.isLoading,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Album> albums,  Album? currentAlbum,  List<DateGroup> dateGroups,  Set<String> selectedIds,  bool isLoading,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _MediaPickerState() when $default != null:
return $default(_that.albums,_that.currentAlbum,_that.dateGroups,_that.selectedIds,_that.isLoading,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _MediaPickerState implements MediaPickerState {
  const _MediaPickerState({final  List<Album> albums = const [], this.currentAlbum, final  List<DateGroup> dateGroups = const [], final  Set<String> selectedIds = const {}, this.isLoading = false, this.error}): _albums = albums,_dateGroups = dateGroups,_selectedIds = selectedIds;
  

/// 相册列表
 final  List<Album> _albums;
/// 相册列表
@override@JsonKey() List<Album> get albums {
  if (_albums is EqualUnmodifiableListView) return _albums;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_albums);
}

/// 当前选中的相册（null 表示 "全部"）
@override final  Album? currentAlbum;
/// 按日期分组的媒体资源
 final  List<DateGroup> _dateGroups;
/// 按日期分组的媒体资源
@override@JsonKey() List<DateGroup> get dateGroups {
  if (_dateGroups is EqualUnmodifiableListView) return _dateGroups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dateGroups);
}

/// 已选中的资源 ID 集合
 final  Set<String> _selectedIds;
/// 已选中的资源 ID 集合
@override@JsonKey() Set<String> get selectedIds {
  if (_selectedIds is EqualUnmodifiableSetView) return _selectedIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_selectedIds);
}

/// 是否正在加载
@override@JsonKey() final  bool isLoading;
/// 错误信息
@override final  String? error;

/// Create a copy of MediaPickerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MediaPickerStateCopyWith<_MediaPickerState> get copyWith => __$MediaPickerStateCopyWithImpl<_MediaPickerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MediaPickerState&&const DeepCollectionEquality().equals(other._albums, _albums)&&(identical(other.currentAlbum, currentAlbum) || other.currentAlbum == currentAlbum)&&const DeepCollectionEquality().equals(other._dateGroups, _dateGroups)&&const DeepCollectionEquality().equals(other._selectedIds, _selectedIds)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_albums),currentAlbum,const DeepCollectionEquality().hash(_dateGroups),const DeepCollectionEquality().hash(_selectedIds),isLoading,error);

@override
String toString() {
  return 'MediaPickerState(albums: $albums, currentAlbum: $currentAlbum, dateGroups: $dateGroups, selectedIds: $selectedIds, isLoading: $isLoading, error: $error)';
}


}

/// @nodoc
abstract mixin class _$MediaPickerStateCopyWith<$Res> implements $MediaPickerStateCopyWith<$Res> {
  factory _$MediaPickerStateCopyWith(_MediaPickerState value, $Res Function(_MediaPickerState) _then) = __$MediaPickerStateCopyWithImpl;
@override @useResult
$Res call({
 List<Album> albums, Album? currentAlbum, List<DateGroup> dateGroups, Set<String> selectedIds, bool isLoading, String? error
});


@override $AlbumCopyWith<$Res>? get currentAlbum;

}
/// @nodoc
class __$MediaPickerStateCopyWithImpl<$Res>
    implements _$MediaPickerStateCopyWith<$Res> {
  __$MediaPickerStateCopyWithImpl(this._self, this._then);

  final _MediaPickerState _self;
  final $Res Function(_MediaPickerState) _then;

/// Create a copy of MediaPickerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? albums = null,Object? currentAlbum = freezed,Object? dateGroups = null,Object? selectedIds = null,Object? isLoading = null,Object? error = freezed,}) {
  return _then(_MediaPickerState(
albums: null == albums ? _self._albums : albums // ignore: cast_nullable_to_non_nullable
as List<Album>,currentAlbum: freezed == currentAlbum ? _self.currentAlbum : currentAlbum // ignore: cast_nullable_to_non_nullable
as Album?,dateGroups: null == dateGroups ? _self._dateGroups : dateGroups // ignore: cast_nullable_to_non_nullable
as List<DateGroup>,selectedIds: null == selectedIds ? _self._selectedIds : selectedIds // ignore: cast_nullable_to_non_nullable
as Set<String>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of MediaPickerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AlbumCopyWith<$Res>? get currentAlbum {
    if (_self.currentAlbum == null) {
    return null;
  }

  return $AlbumCopyWith<$Res>(_self.currentAlbum!, (value) {
    return _then(_self.copyWith(currentAlbum: value));
  });
}
}

// dart format on
