// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'permission_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PermissionState {

 LocationPermission get locationPermission; bool get notificationGranted; bool get batteryOptimizationIgnored; bool get overlayGranted;
/// Create a copy of PermissionState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PermissionStateCopyWith<PermissionState> get copyWith => _$PermissionStateCopyWithImpl<PermissionState>(this as PermissionState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PermissionState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PermissionState&&(identical(other.locationPermission, _this.locationPermission) || other.locationPermission == _this.locationPermission)&&(identical(other.notificationGranted, _this.notificationGranted) || other.notificationGranted == _this.notificationGranted)&&(identical(other.batteryOptimizationIgnored, _this.batteryOptimizationIgnored) || other.batteryOptimizationIgnored == _this.batteryOptimizationIgnored)&&(identical(other.overlayGranted, _this.overlayGranted) || other.overlayGranted == _this.overlayGranted));
}


@override
int get hashCode {
  final _this = this as PermissionState;
  return Object.hash(runtimeType,_this.locationPermission,_this.notificationGranted,_this.batteryOptimizationIgnored,_this.overlayGranted);
}

@override
String toString() {
  final _this = this as PermissionState;
  return 'PermissionState(locationPermission: ${_this.locationPermission}, notificationGranted: ${_this.notificationGranted}, batteryOptimizationIgnored: ${_this.batteryOptimizationIgnored}, overlayGranted: ${_this.overlayGranted})';
}


}

/// @nodoc
abstract mixin class $PermissionStateCopyWith<$Res>  {
  factory $PermissionStateCopyWith(PermissionState value, $Res Function(PermissionState) _then) = _$PermissionStateCopyWithImpl;
@useResult
$Res call({
 LocationPermission locationPermission, bool notificationGranted, bool batteryOptimizationIgnored, bool overlayGranted
});




}
/// @nodoc
class _$PermissionStateCopyWithImpl<$Res>
    implements $PermissionStateCopyWith<$Res> {
  _$PermissionStateCopyWithImpl(this._self, this._then);

  final PermissionState _self;
  final $Res Function(PermissionState) _then;

/// Create a copy of PermissionState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? locationPermission = null,Object? notificationGranted = null,Object? batteryOptimizationIgnored = null,Object? overlayGranted = null,}) {
  return _then(PermissionState(
locationPermission: null == locationPermission ? _self.locationPermission : locationPermission // ignore: cast_nullable_to_non_nullable
as LocationPermission,notificationGranted: null == notificationGranted ? _self.notificationGranted : notificationGranted // ignore: cast_nullable_to_non_nullable
as bool,batteryOptimizationIgnored: null == batteryOptimizationIgnored ? _self.batteryOptimizationIgnored : batteryOptimizationIgnored // ignore: cast_nullable_to_non_nullable
as bool,overlayGranted: null == overlayGranted ? _self.overlayGranted : overlayGranted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PermissionState].
extension PermissionStatePatterns on PermissionState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PermissionState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PermissionState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PermissionState value)  $default,){
final _that = this;
switch (_that) {
case _PermissionState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PermissionState value)?  $default,){
final _that = this;
switch (_that) {
case _PermissionState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LocationPermission locationPermission,  bool notificationGranted,  bool batteryOptimizationIgnored,  bool overlayGranted)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PermissionState() when $default != null:
return $default(_that.locationPermission,_that.notificationGranted,_that.batteryOptimizationIgnored,_that.overlayGranted);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LocationPermission locationPermission,  bool notificationGranted,  bool batteryOptimizationIgnored,  bool overlayGranted)  $default,) {final _that = this;
switch (_that) {
case _PermissionState():
return $default(_that.locationPermission,_that.notificationGranted,_that.batteryOptimizationIgnored,_that.overlayGranted);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LocationPermission locationPermission,  bool notificationGranted,  bool batteryOptimizationIgnored,  bool overlayGranted)?  $default,) {final _that = this;
switch (_that) {
case _PermissionState() when $default != null:
return $default(_that.locationPermission,_that.notificationGranted,_that.batteryOptimizationIgnored,_that.overlayGranted);case _:
  return null;

}
}

}

/// @nodoc


class _PermissionState extends PermissionState {
  const _PermissionState({this.locationPermission = LocationPermission.denied, this.notificationGranted = false, this.batteryOptimizationIgnored = false, this.overlayGranted = false}): super._();
  

@override@JsonKey() final  LocationPermission locationPermission;
@override@JsonKey() final  bool notificationGranted;
@override@JsonKey() final  bool batteryOptimizationIgnored;
@override@JsonKey() final  bool overlayGranted;

/// Create a copy of PermissionState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PermissionStateCopyWith<_PermissionState> get copyWith => __$PermissionStateCopyWithImpl<_PermissionState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PermissionState&&(identical(other.locationPermission, locationPermission) || other.locationPermission == locationPermission)&&(identical(other.notificationGranted, notificationGranted) || other.notificationGranted == notificationGranted)&&(identical(other.batteryOptimizationIgnored, batteryOptimizationIgnored) || other.batteryOptimizationIgnored == batteryOptimizationIgnored)&&(identical(other.overlayGranted, overlayGranted) || other.overlayGranted == overlayGranted));
}


@override
int get hashCode {
    return Object.hash(runtimeType,locationPermission,notificationGranted,batteryOptimizationIgnored,overlayGranted);
}

@override
String toString() {
    return 'PermissionState(locationPermission: $locationPermission, notificationGranted: $notificationGranted, batteryOptimizationIgnored: $batteryOptimizationIgnored, overlayGranted: $overlayGranted)';
}


}

/// @nodoc
abstract mixin class _$PermissionStateCopyWith<$Res> implements $PermissionStateCopyWith<$Res> {
  factory _$PermissionStateCopyWith(_PermissionState value, $Res Function(_PermissionState) _then) = __$PermissionStateCopyWithImpl;
@override @useResult
$Res call({
 LocationPermission locationPermission, bool notificationGranted, bool batteryOptimizationIgnored, bool overlayGranted
});




}
/// @nodoc
class __$PermissionStateCopyWithImpl<$Res>
    implements _$PermissionStateCopyWith<$Res> {
  __$PermissionStateCopyWithImpl(this._self, this._then);

  final _PermissionState _self;
  final $Res Function(_PermissionState) _then;

/// Create a copy of PermissionState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? locationPermission = null,Object? notificationGranted = null,Object? batteryOptimizationIgnored = null,Object? overlayGranted = null,}) {
  return _then(_PermissionState(
locationPermission: null == locationPermission ? _self.locationPermission : locationPermission // ignore: cast_nullable_to_non_nullable
as LocationPermission,notificationGranted: null == notificationGranted ? _self.notificationGranted : notificationGranted // ignore: cast_nullable_to_non_nullable
as bool,batteryOptimizationIgnored: null == batteryOptimizationIgnored ? _self.batteryOptimizationIgnored : batteryOptimizationIgnored // ignore: cast_nullable_to_non_nullable
as bool,overlayGranted: null == overlayGranted ? _self.overlayGranted : overlayGranted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
