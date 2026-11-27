// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'alarm_notifier.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AlarmState {

 bool get isActive; LocationModel? get destination; DateTime? get triggeredAt; int get snoozeCount; DateTime? get snoozeUntil;
/// Create a copy of AlarmState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AlarmStateCopyWith<AlarmState> get copyWith => _$AlarmStateCopyWithImpl<AlarmState>(this as AlarmState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AlarmState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AlarmState&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.destination, _this.destination) || other.destination == _this.destination)&&(identical(other.triggeredAt, _this.triggeredAt) || other.triggeredAt == _this.triggeredAt)&&(identical(other.snoozeCount, _this.snoozeCount) || other.snoozeCount == _this.snoozeCount)&&(identical(other.snoozeUntil, _this.snoozeUntil) || other.snoozeUntil == _this.snoozeUntil));
}


@override
int get hashCode {
  final _this = this as AlarmState;
  return Object.hash(runtimeType,_this.isActive,_this.destination,_this.triggeredAt,_this.snoozeCount,_this.snoozeUntil);
}

@override
String toString() {
  final _this = this as AlarmState;
  return 'AlarmState(isActive: ${_this.isActive}, destination: ${_this.destination}, triggeredAt: ${_this.triggeredAt}, snoozeCount: ${_this.snoozeCount}, snoozeUntil: ${_this.snoozeUntil})';
}


}

/// @nodoc
abstract mixin class $AlarmStateCopyWith<$Res>  {
  factory $AlarmStateCopyWith(AlarmState value, $Res Function(AlarmState) _then) = _$AlarmStateCopyWithImpl;
@useResult
$Res call({
 bool isActive, LocationModel? destination, DateTime? triggeredAt, int snoozeCount, DateTime? snoozeUntil
});




}
/// @nodoc
class _$AlarmStateCopyWithImpl<$Res>
    implements $AlarmStateCopyWith<$Res> {
  _$AlarmStateCopyWithImpl(this._self, this._then);

  final AlarmState _self;
  final $Res Function(AlarmState) _then;

/// Create a copy of AlarmState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isActive = null,Object? destination = freezed,Object? triggeredAt = freezed,Object? snoozeCount = null,Object? snoozeUntil = freezed,}) {
  return _then(AlarmState(
isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,destination: freezed == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as LocationModel?,triggeredAt: freezed == triggeredAt ? _self.triggeredAt : triggeredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,snoozeCount: null == snoozeCount ? _self.snoozeCount : snoozeCount // ignore: cast_nullable_to_non_nullable
as int,snoozeUntil: freezed == snoozeUntil ? _self.snoozeUntil : snoozeUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [AlarmState].
extension AlarmStatePatterns on AlarmState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AlarmState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AlarmState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AlarmState value)  $default,){
final _that = this;
switch (_that) {
case _AlarmState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AlarmState value)?  $default,){
final _that = this;
switch (_that) {
case _AlarmState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isActive,  LocationModel? destination,  DateTime? triggeredAt,  int snoozeCount,  DateTime? snoozeUntil)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AlarmState() when $default != null:
return $default(_that.isActive,_that.destination,_that.triggeredAt,_that.snoozeCount,_that.snoozeUntil);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isActive,  LocationModel? destination,  DateTime? triggeredAt,  int snoozeCount,  DateTime? snoozeUntil)  $default,) {final _that = this;
switch (_that) {
case _AlarmState():
return $default(_that.isActive,_that.destination,_that.triggeredAt,_that.snoozeCount,_that.snoozeUntil);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isActive,  LocationModel? destination,  DateTime? triggeredAt,  int snoozeCount,  DateTime? snoozeUntil)?  $default,) {final _that = this;
switch (_that) {
case _AlarmState() when $default != null:
return $default(_that.isActive,_that.destination,_that.triggeredAt,_that.snoozeCount,_that.snoozeUntil);case _:
  return null;

}
}

}

/// @nodoc


class _AlarmState extends AlarmState {
  const _AlarmState({this.isActive = false, this.destination, this.triggeredAt, this.snoozeCount = 0, this.snoozeUntil}): super._();
  

@override@JsonKey() final  bool isActive;
@override final  LocationModel? destination;
@override final  DateTime? triggeredAt;
@override@JsonKey() final  int snoozeCount;
@override final  DateTime? snoozeUntil;

/// Create a copy of AlarmState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AlarmStateCopyWith<_AlarmState> get copyWith => __$AlarmStateCopyWithImpl<_AlarmState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AlarmState&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.destination, destination) || other.destination == destination)&&(identical(other.triggeredAt, triggeredAt) || other.triggeredAt == triggeredAt)&&(identical(other.snoozeCount, snoozeCount) || other.snoozeCount == snoozeCount)&&(identical(other.snoozeUntil, snoozeUntil) || other.snoozeUntil == snoozeUntil));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isActive,destination,triggeredAt,snoozeCount,snoozeUntil);
}

@override
String toString() {
    return 'AlarmState(isActive: $isActive, destination: $destination, triggeredAt: $triggeredAt, snoozeCount: $snoozeCount, snoozeUntil: $snoozeUntil)';
}


}

/// @nodoc
abstract mixin class _$AlarmStateCopyWith<$Res> implements $AlarmStateCopyWith<$Res> {
  factory _$AlarmStateCopyWith(_AlarmState value, $Res Function(_AlarmState) _then) = __$AlarmStateCopyWithImpl;
@override @useResult
$Res call({
 bool isActive, LocationModel? destination, DateTime? triggeredAt, int snoozeCount, DateTime? snoozeUntil
});




}
/// @nodoc
class __$AlarmStateCopyWithImpl<$Res>
    implements _$AlarmStateCopyWith<$Res> {
  __$AlarmStateCopyWithImpl(this._self, this._then);

  final _AlarmState _self;
  final $Res Function(_AlarmState) _then;

/// Create a copy of AlarmState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isActive = null,Object? destination = freezed,Object? triggeredAt = freezed,Object? snoozeCount = null,Object? snoozeUntil = freezed,}) {
  return _then(_AlarmState(
isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,destination: freezed == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as LocationModel?,triggeredAt: freezed == triggeredAt ? _self.triggeredAt : triggeredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,snoozeCount: null == snoozeCount ? _self.snoozeCount : snoozeCount // ignore: cast_nullable_to_non_nullable
as int,snoozeUntil: freezed == snoozeUntil ? _self.snoozeUntil : snoozeUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
