// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tracking_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TrackingState {

 bool get isTracking; bool get isInitializing; String? get activeTripId; Position? get lastKnownPosition; String? get errorMessage; TrackingErrorKind? get errorKind; bool get isApproaching; double? get lastEventDistanceMeters; DateTime? get lastEventAt;
/// Create a copy of TrackingState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TrackingStateCopyWith<TrackingState> get copyWith => _$TrackingStateCopyWithImpl<TrackingState>(this as TrackingState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TrackingState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TrackingState&&(identical(other.isTracking, _this.isTracking) || other.isTracking == _this.isTracking)&&(identical(other.isInitializing, _this.isInitializing) || other.isInitializing == _this.isInitializing)&&(identical(other.activeTripId, _this.activeTripId) || other.activeTripId == _this.activeTripId)&&(identical(other.lastKnownPosition, _this.lastKnownPosition) || other.lastKnownPosition == _this.lastKnownPosition)&&(identical(other.errorMessage, _this.errorMessage) || other.errorMessage == _this.errorMessage)&&(identical(other.errorKind, _this.errorKind) || other.errorKind == _this.errorKind)&&(identical(other.isApproaching, _this.isApproaching) || other.isApproaching == _this.isApproaching)&&(identical(other.lastEventDistanceMeters, _this.lastEventDistanceMeters) || other.lastEventDistanceMeters == _this.lastEventDistanceMeters)&&(identical(other.lastEventAt, _this.lastEventAt) || other.lastEventAt == _this.lastEventAt));
}


@override
int get hashCode {
  final _this = this as TrackingState;
  return Object.hash(runtimeType,_this.isTracking,_this.isInitializing,_this.activeTripId,_this.lastKnownPosition,_this.errorMessage,_this.errorKind,_this.isApproaching,_this.lastEventDistanceMeters,_this.lastEventAt);
}

@override
String toString() {
  final _this = this as TrackingState;
  return 'TrackingState(isTracking: ${_this.isTracking}, isInitializing: ${_this.isInitializing}, activeTripId: ${_this.activeTripId}, lastKnownPosition: ${_this.lastKnownPosition}, errorMessage: ${_this.errorMessage}, errorKind: ${_this.errorKind}, isApproaching: ${_this.isApproaching}, lastEventDistanceMeters: ${_this.lastEventDistanceMeters}, lastEventAt: ${_this.lastEventAt})';
}


}

/// @nodoc
abstract mixin class $TrackingStateCopyWith<$Res>  {
  factory $TrackingStateCopyWith(TrackingState value, $Res Function(TrackingState) _then) = _$TrackingStateCopyWithImpl;
@useResult
$Res call({
 bool isTracking, bool isInitializing, String? activeTripId, Position? lastKnownPosition, String? errorMessage, TrackingErrorKind? errorKind, bool isApproaching, double? lastEventDistanceMeters, DateTime? lastEventAt
});




}
/// @nodoc
class _$TrackingStateCopyWithImpl<$Res>
    implements $TrackingStateCopyWith<$Res> {
  _$TrackingStateCopyWithImpl(this._self, this._then);

  final TrackingState _self;
  final $Res Function(TrackingState) _then;

/// Create a copy of TrackingState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isTracking = null,Object? isInitializing = null,Object? activeTripId = freezed,Object? lastKnownPosition = freezed,Object? errorMessage = freezed,Object? errorKind = freezed,Object? isApproaching = null,Object? lastEventDistanceMeters = freezed,Object? lastEventAt = freezed,}) {
  return _then(TrackingState(
isTracking: null == isTracking ? _self.isTracking : isTracking // ignore: cast_nullable_to_non_nullable
as bool,isInitializing: null == isInitializing ? _self.isInitializing : isInitializing // ignore: cast_nullable_to_non_nullable
as bool,activeTripId: freezed == activeTripId ? _self.activeTripId : activeTripId // ignore: cast_nullable_to_non_nullable
as String?,lastKnownPosition: freezed == lastKnownPosition ? _self.lastKnownPosition : lastKnownPosition // ignore: cast_nullable_to_non_nullable
as Position?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,errorKind: freezed == errorKind ? _self.errorKind : errorKind // ignore: cast_nullable_to_non_nullable
as TrackingErrorKind?,isApproaching: null == isApproaching ? _self.isApproaching : isApproaching // ignore: cast_nullable_to_non_nullable
as bool,lastEventDistanceMeters: freezed == lastEventDistanceMeters ? _self.lastEventDistanceMeters : lastEventDistanceMeters // ignore: cast_nullable_to_non_nullable
as double?,lastEventAt: freezed == lastEventAt ? _self.lastEventAt : lastEventAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [TrackingState].
extension TrackingStatePatterns on TrackingState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TrackingState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TrackingState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TrackingState value)  $default,){
final _that = this;
switch (_that) {
case _TrackingState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TrackingState value)?  $default,){
final _that = this;
switch (_that) {
case _TrackingState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isTracking,  bool isInitializing,  String? activeTripId,  Position? lastKnownPosition,  String? errorMessage,  TrackingErrorKind? errorKind,  bool isApproaching,  double? lastEventDistanceMeters,  DateTime? lastEventAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TrackingState() when $default != null:
return $default(_that.isTracking,_that.isInitializing,_that.activeTripId,_that.lastKnownPosition,_that.errorMessage,_that.errorKind,_that.isApproaching,_that.lastEventDistanceMeters,_that.lastEventAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isTracking,  bool isInitializing,  String? activeTripId,  Position? lastKnownPosition,  String? errorMessage,  TrackingErrorKind? errorKind,  bool isApproaching,  double? lastEventDistanceMeters,  DateTime? lastEventAt)  $default,) {final _that = this;
switch (_that) {
case _TrackingState():
return $default(_that.isTracking,_that.isInitializing,_that.activeTripId,_that.lastKnownPosition,_that.errorMessage,_that.errorKind,_that.isApproaching,_that.lastEventDistanceMeters,_that.lastEventAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isTracking,  bool isInitializing,  String? activeTripId,  Position? lastKnownPosition,  String? errorMessage,  TrackingErrorKind? errorKind,  bool isApproaching,  double? lastEventDistanceMeters,  DateTime? lastEventAt)?  $default,) {final _that = this;
switch (_that) {
case _TrackingState() when $default != null:
return $default(_that.isTracking,_that.isInitializing,_that.activeTripId,_that.lastKnownPosition,_that.errorMessage,_that.errorKind,_that.isApproaching,_that.lastEventDistanceMeters,_that.lastEventAt);case _:
  return null;

}
}

}

/// @nodoc


class _TrackingState extends TrackingState {
  const _TrackingState({this.isTracking = false, this.isInitializing = false, this.activeTripId, this.lastKnownPosition, this.errorMessage, this.errorKind, this.isApproaching = false, this.lastEventDistanceMeters, this.lastEventAt}): super._();
  

@override@JsonKey() final  bool isTracking;
@override@JsonKey() final  bool isInitializing;
@override final  String? activeTripId;
@override final  Position? lastKnownPosition;
@override final  String? errorMessage;
@override final  TrackingErrorKind? errorKind;
@override@JsonKey() final  bool isApproaching;
@override final  double? lastEventDistanceMeters;
@override final  DateTime? lastEventAt;

/// Create a copy of TrackingState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TrackingStateCopyWith<_TrackingState> get copyWith => __$TrackingStateCopyWithImpl<_TrackingState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TrackingState&&(identical(other.isTracking, isTracking) || other.isTracking == isTracking)&&(identical(other.isInitializing, isInitializing) || other.isInitializing == isInitializing)&&(identical(other.activeTripId, activeTripId) || other.activeTripId == activeTripId)&&(identical(other.lastKnownPosition, lastKnownPosition) || other.lastKnownPosition == lastKnownPosition)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.errorKind, errorKind) || other.errorKind == errorKind)&&(identical(other.isApproaching, isApproaching) || other.isApproaching == isApproaching)&&(identical(other.lastEventDistanceMeters, lastEventDistanceMeters) || other.lastEventDistanceMeters == lastEventDistanceMeters)&&(identical(other.lastEventAt, lastEventAt) || other.lastEventAt == lastEventAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isTracking,isInitializing,activeTripId,lastKnownPosition,errorMessage,errorKind,isApproaching,lastEventDistanceMeters,lastEventAt);
}

@override
String toString() {
    return 'TrackingState(isTracking: $isTracking, isInitializing: $isInitializing, activeTripId: $activeTripId, lastKnownPosition: $lastKnownPosition, errorMessage: $errorMessage, errorKind: $errorKind, isApproaching: $isApproaching, lastEventDistanceMeters: $lastEventDistanceMeters, lastEventAt: $lastEventAt)';
}


}

/// @nodoc
abstract mixin class _$TrackingStateCopyWith<$Res> implements $TrackingStateCopyWith<$Res> {
  factory _$TrackingStateCopyWith(_TrackingState value, $Res Function(_TrackingState) _then) = __$TrackingStateCopyWithImpl;
@override @useResult
$Res call({
 bool isTracking, bool isInitializing, String? activeTripId, Position? lastKnownPosition, String? errorMessage, TrackingErrorKind? errorKind, bool isApproaching, double? lastEventDistanceMeters, DateTime? lastEventAt
});




}
/// @nodoc
class __$TrackingStateCopyWithImpl<$Res>
    implements _$TrackingStateCopyWith<$Res> {
  __$TrackingStateCopyWithImpl(this._self, this._then);

  final _TrackingState _self;
  final $Res Function(_TrackingState) _then;

/// Create a copy of TrackingState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isTracking = null,Object? isInitializing = null,Object? activeTripId = freezed,Object? lastKnownPosition = freezed,Object? errorMessage = freezed,Object? errorKind = freezed,Object? isApproaching = null,Object? lastEventDistanceMeters = freezed,Object? lastEventAt = freezed,}) {
  return _then(_TrackingState(
isTracking: null == isTracking ? _self.isTracking : isTracking // ignore: cast_nullable_to_non_nullable
as bool,isInitializing: null == isInitializing ? _self.isInitializing : isInitializing // ignore: cast_nullable_to_non_nullable
as bool,activeTripId: freezed == activeTripId ? _self.activeTripId : activeTripId // ignore: cast_nullable_to_non_nullable
as String?,lastKnownPosition: freezed == lastKnownPosition ? _self.lastKnownPosition : lastKnownPosition // ignore: cast_nullable_to_non_nullable
as Position?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,errorKind: freezed == errorKind ? _self.errorKind : errorKind // ignore: cast_nullable_to_non_nullable
as TrackingErrorKind?,isApproaching: null == isApproaching ? _self.isApproaching : isApproaching // ignore: cast_nullable_to_non_nullable
as bool,lastEventDistanceMeters: freezed == lastEventDistanceMeters ? _self.lastEventDistanceMeters : lastEventDistanceMeters // ignore: cast_nullable_to_non_nullable
as double?,lastEventAt: freezed == lastEventAt ? _self.lastEventAt : lastEventAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
