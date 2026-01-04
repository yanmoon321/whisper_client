// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'date_group.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DateGroup {

/// 分组日期
 DateTime get date;/// 该日期下的媒体资源列表
 List<MediaAsset> get assets;
/// Create a copy of DateGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DateGroupCopyWith<DateGroup> get copyWith => _$DateGroupCopyWithImpl<DateGroup>(this as DateGroup, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DateGroup&&(identical(other.date, date) || other.date == date)&&const DeepCollectionEquality().equals(other.assets, assets));
}


@override
int get hashCode => Object.hash(runtimeType,date,const DeepCollectionEquality().hash(assets));

@override
String toString() {
  return 'DateGroup(date: $date, assets: $assets)';
}


}

/// @nodoc
abstract mixin class $DateGroupCopyWith<$Res>  {
  factory $DateGroupCopyWith(DateGroup value, $Res Function(DateGroup) _then) = _$DateGroupCopyWithImpl;
@useResult
$Res call({
 DateTime date, List<MediaAsset> assets
});




}
/// @nodoc
class _$DateGroupCopyWithImpl<$Res>
    implements $DateGroupCopyWith<$Res> {
  _$DateGroupCopyWithImpl(this._self, this._then);

  final DateGroup _self;
  final $Res Function(DateGroup) _then;

/// Create a copy of DateGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? assets = null,}) {
  return _then(_self.copyWith(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,assets: null == assets ? _self.assets : assets // ignore: cast_nullable_to_non_nullable
as List<MediaAsset>,
  ));
}

}


/// Adds pattern-matching-related methods to [DateGroup].
extension DateGroupPatterns on DateGroup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DateGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DateGroup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DateGroup value)  $default,){
final _that = this;
switch (_that) {
case _DateGroup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DateGroup value)?  $default,){
final _that = this;
switch (_that) {
case _DateGroup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime date,  List<MediaAsset> assets)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DateGroup() when $default != null:
return $default(_that.date,_that.assets);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime date,  List<MediaAsset> assets)  $default,) {final _that = this;
switch (_that) {
case _DateGroup():
return $default(_that.date,_that.assets);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime date,  List<MediaAsset> assets)?  $default,) {final _that = this;
switch (_that) {
case _DateGroup() when $default != null:
return $default(_that.date,_that.assets);case _:
  return null;

}
}

}

/// @nodoc


class _DateGroup implements DateGroup {
  const _DateGroup({required this.date, required final  List<MediaAsset> assets}): _assets = assets;
  

/// 分组日期
@override final  DateTime date;
/// 该日期下的媒体资源列表
 final  List<MediaAsset> _assets;
/// 该日期下的媒体资源列表
@override List<MediaAsset> get assets {
  if (_assets is EqualUnmodifiableListView) return _assets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_assets);
}


/// Create a copy of DateGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DateGroupCopyWith<_DateGroup> get copyWith => __$DateGroupCopyWithImpl<_DateGroup>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DateGroup&&(identical(other.date, date) || other.date == date)&&const DeepCollectionEquality().equals(other._assets, _assets));
}


@override
int get hashCode => Object.hash(runtimeType,date,const DeepCollectionEquality().hash(_assets));

@override
String toString() {
  return 'DateGroup(date: $date, assets: $assets)';
}


}

/// @nodoc
abstract mixin class _$DateGroupCopyWith<$Res> implements $DateGroupCopyWith<$Res> {
  factory _$DateGroupCopyWith(_DateGroup value, $Res Function(_DateGroup) _then) = __$DateGroupCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, List<MediaAsset> assets
});




}
/// @nodoc
class __$DateGroupCopyWithImpl<$Res>
    implements _$DateGroupCopyWith<$Res> {
  __$DateGroupCopyWithImpl(this._self, this._then);

  final _DateGroup _self;
  final $Res Function(_DateGroup) _then;

/// Create a copy of DateGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? assets = null,}) {
  return _then(_DateGroup(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,assets: null == assets ? _self._assets : assets // ignore: cast_nullable_to_non_nullable
as List<MediaAsset>,
  ));
}


}

// dart format on
