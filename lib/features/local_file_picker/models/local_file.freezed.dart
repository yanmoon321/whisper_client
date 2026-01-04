// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'local_file.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LocalFile {

/// 文件完整路径
 String get path;/// 文件名
 String get name;/// 是否是目录
 bool get isDirectory;/// 文件大小（字节），目录为 0
 int get size;/// 修改时间
 DateTime? get modifiedTime;/// 文件扩展名（小写，不含点）
 String get extension;
/// Create a copy of LocalFile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocalFileCopyWith<LocalFile> get copyWith => _$LocalFileCopyWithImpl<LocalFile>(this as LocalFile, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LocalFile&&(identical(other.path, path) || other.path == path)&&(identical(other.name, name) || other.name == name)&&(identical(other.isDirectory, isDirectory) || other.isDirectory == isDirectory)&&(identical(other.size, size) || other.size == size)&&(identical(other.modifiedTime, modifiedTime) || other.modifiedTime == modifiedTime)&&(identical(other.extension, extension) || other.extension == extension));
}


@override
int get hashCode => Object.hash(runtimeType,path,name,isDirectory,size,modifiedTime,extension);

@override
String toString() {
  return 'LocalFile(path: $path, name: $name, isDirectory: $isDirectory, size: $size, modifiedTime: $modifiedTime, extension: $extension)';
}


}

/// @nodoc
abstract mixin class $LocalFileCopyWith<$Res>  {
  factory $LocalFileCopyWith(LocalFile value, $Res Function(LocalFile) _then) = _$LocalFileCopyWithImpl;
@useResult
$Res call({
 String path, String name, bool isDirectory, int size, DateTime? modifiedTime, String extension
});




}
/// @nodoc
class _$LocalFileCopyWithImpl<$Res>
    implements $LocalFileCopyWith<$Res> {
  _$LocalFileCopyWithImpl(this._self, this._then);

  final LocalFile _self;
  final $Res Function(LocalFile) _then;

/// Create a copy of LocalFile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? path = null,Object? name = null,Object? isDirectory = null,Object? size = null,Object? modifiedTime = freezed,Object? extension = null,}) {
  return _then(_self.copyWith(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isDirectory: null == isDirectory ? _self.isDirectory : isDirectory // ignore: cast_nullable_to_non_nullable
as bool,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,modifiedTime: freezed == modifiedTime ? _self.modifiedTime : modifiedTime // ignore: cast_nullable_to_non_nullable
as DateTime?,extension: null == extension ? _self.extension : extension // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [LocalFile].
extension LocalFilePatterns on LocalFile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LocalFile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LocalFile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LocalFile value)  $default,){
final _that = this;
switch (_that) {
case _LocalFile():
return $default(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LocalFile value)?  $default,){
final _that = this;
switch (_that) {
case _LocalFile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String path,  String name,  bool isDirectory,  int size,  DateTime? modifiedTime,  String extension)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LocalFile() when $default != null:
return $default(_that.path,_that.name,_that.isDirectory,_that.size,_that.modifiedTime,_that.extension);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String path,  String name,  bool isDirectory,  int size,  DateTime? modifiedTime,  String extension)  $default,) {final _that = this;
switch (_that) {
case _LocalFile():
return $default(_that.path,_that.name,_that.isDirectory,_that.size,_that.modifiedTime,_that.extension);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String path,  String name,  bool isDirectory,  int size,  DateTime? modifiedTime,  String extension)?  $default,) {final _that = this;
switch (_that) {
case _LocalFile() when $default != null:
return $default(_that.path,_that.name,_that.isDirectory,_that.size,_that.modifiedTime,_that.extension);case _:
  return null;

}
}

}

/// @nodoc


class _LocalFile extends LocalFile {
  const _LocalFile({required this.path, required this.name, required this.isDirectory, this.size = 0, this.modifiedTime, this.extension = ''}): super._();
  

/// 文件完整路径
@override final  String path;
/// 文件名
@override final  String name;
/// 是否是目录
@override final  bool isDirectory;
/// 文件大小（字节），目录为 0
@override@JsonKey() final  int size;
/// 修改时间
@override final  DateTime? modifiedTime;
/// 文件扩展名（小写，不含点）
@override@JsonKey() final  String extension;

/// Create a copy of LocalFile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LocalFileCopyWith<_LocalFile> get copyWith => __$LocalFileCopyWithImpl<_LocalFile>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LocalFile&&(identical(other.path, path) || other.path == path)&&(identical(other.name, name) || other.name == name)&&(identical(other.isDirectory, isDirectory) || other.isDirectory == isDirectory)&&(identical(other.size, size) || other.size == size)&&(identical(other.modifiedTime, modifiedTime) || other.modifiedTime == modifiedTime)&&(identical(other.extension, extension) || other.extension == extension));
}


@override
int get hashCode => Object.hash(runtimeType,path,name,isDirectory,size,modifiedTime,extension);

@override
String toString() {
  return 'LocalFile(path: $path, name: $name, isDirectory: $isDirectory, size: $size, modifiedTime: $modifiedTime, extension: $extension)';
}


}

/// @nodoc
abstract mixin class _$LocalFileCopyWith<$Res> implements $LocalFileCopyWith<$Res> {
  factory _$LocalFileCopyWith(_LocalFile value, $Res Function(_LocalFile) _then) = __$LocalFileCopyWithImpl;
@override @useResult
$Res call({
 String path, String name, bool isDirectory, int size, DateTime? modifiedTime, String extension
});




}
/// @nodoc
class __$LocalFileCopyWithImpl<$Res>
    implements _$LocalFileCopyWith<$Res> {
  __$LocalFileCopyWithImpl(this._self, this._then);

  final _LocalFile _self;
  final $Res Function(_LocalFile) _then;

/// Create a copy of LocalFile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? path = null,Object? name = null,Object? isDirectory = null,Object? size = null,Object? modifiedTime = freezed,Object? extension = null,}) {
  return _then(_LocalFile(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isDirectory: null == isDirectory ? _self.isDirectory : isDirectory // ignore: cast_nullable_to_non_nullable
as bool,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,modifiedTime: freezed == modifiedTime ? _self.modifiedTime : modifiedTime // ignore: cast_nullable_to_non_nullable
as DateTime?,extension: null == extension ? _self.extension : extension // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
