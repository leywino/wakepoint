// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'settings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SettingsState {

 AppTheme get theme; bool get onboardingCompleted; bool get routeRecordingEnabled; bool get enableAlarmVibration; bool get enablePersistentNotification; bool get useOverlayAlarmFeature; double get notificationDistanceThresholdKm; bool get isNotificationThresholdEnabled; UnitSystem get preferredUnitSystem; int get alarmPlaybackDurationSeconds; AlarmSoundType get alarmSoundType; List<int> get alarmVibrationPattern; List<int> get alarmVibrationIntensities;
/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SettingsStateCopyWith<SettingsState> get copyWith => _$SettingsStateCopyWithImpl<SettingsState>(this as SettingsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SettingsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SettingsState&&(identical(other.theme, _this.theme) || other.theme == _this.theme)&&(identical(other.onboardingCompleted, _this.onboardingCompleted) || other.onboardingCompleted == _this.onboardingCompleted)&&(identical(other.routeRecordingEnabled, _this.routeRecordingEnabled) || other.routeRecordingEnabled == _this.routeRecordingEnabled)&&(identical(other.enableAlarmVibration, _this.enableAlarmVibration) || other.enableAlarmVibration == _this.enableAlarmVibration)&&(identical(other.enablePersistentNotification, _this.enablePersistentNotification) || other.enablePersistentNotification == _this.enablePersistentNotification)&&(identical(other.useOverlayAlarmFeature, _this.useOverlayAlarmFeature) || other.useOverlayAlarmFeature == _this.useOverlayAlarmFeature)&&(identical(other.notificationDistanceThresholdKm, _this.notificationDistanceThresholdKm) || other.notificationDistanceThresholdKm == _this.notificationDistanceThresholdKm)&&(identical(other.isNotificationThresholdEnabled, _this.isNotificationThresholdEnabled) || other.isNotificationThresholdEnabled == _this.isNotificationThresholdEnabled)&&(identical(other.preferredUnitSystem, _this.preferredUnitSystem) || other.preferredUnitSystem == _this.preferredUnitSystem)&&(identical(other.alarmPlaybackDurationSeconds, _this.alarmPlaybackDurationSeconds) || other.alarmPlaybackDurationSeconds == _this.alarmPlaybackDurationSeconds)&&(identical(other.alarmSoundType, _this.alarmSoundType) || other.alarmSoundType == _this.alarmSoundType)&&const DeepCollectionEquality().equals(other.alarmVibrationPattern, _this.alarmVibrationPattern)&&const DeepCollectionEquality().equals(other.alarmVibrationIntensities, _this.alarmVibrationIntensities));
}


@override
int get hashCode {
  final _this = this as SettingsState;
  return Object.hash(runtimeType,_this.theme,_this.onboardingCompleted,_this.routeRecordingEnabled,_this.enableAlarmVibration,_this.enablePersistentNotification,_this.useOverlayAlarmFeature,_this.notificationDistanceThresholdKm,_this.isNotificationThresholdEnabled,_this.preferredUnitSystem,_this.alarmPlaybackDurationSeconds,_this.alarmSoundType,const DeepCollectionEquality().hash(_this.alarmVibrationPattern),const DeepCollectionEquality().hash(_this.alarmVibrationIntensities));
}

@override
String toString() {
  final _this = this as SettingsState;
  return 'SettingsState(theme: ${_this.theme}, onboardingCompleted: ${_this.onboardingCompleted}, routeRecordingEnabled: ${_this.routeRecordingEnabled}, enableAlarmVibration: ${_this.enableAlarmVibration}, enablePersistentNotification: ${_this.enablePersistentNotification}, useOverlayAlarmFeature: ${_this.useOverlayAlarmFeature}, notificationDistanceThresholdKm: ${_this.notificationDistanceThresholdKm}, isNotificationThresholdEnabled: ${_this.isNotificationThresholdEnabled}, preferredUnitSystem: ${_this.preferredUnitSystem}, alarmPlaybackDurationSeconds: ${_this.alarmPlaybackDurationSeconds}, alarmSoundType: ${_this.alarmSoundType}, alarmVibrationPattern: ${_this.alarmVibrationPattern}, alarmVibrationIntensities: ${_this.alarmVibrationIntensities})';
}


}

/// @nodoc
abstract mixin class $SettingsStateCopyWith<$Res>  {
  factory $SettingsStateCopyWith(SettingsState value, $Res Function(SettingsState) _then) = _$SettingsStateCopyWithImpl;
@useResult
$Res call({
 AppTheme theme, bool onboardingCompleted, bool routeRecordingEnabled, bool enableAlarmVibration, bool enablePersistentNotification, bool useOverlayAlarmFeature, double notificationDistanceThresholdKm, bool isNotificationThresholdEnabled, UnitSystem preferredUnitSystem, int alarmPlaybackDurationSeconds, AlarmSoundType alarmSoundType, List<int> alarmVibrationPattern, List<int> alarmVibrationIntensities
});




}
/// @nodoc
class _$SettingsStateCopyWithImpl<$Res>
    implements $SettingsStateCopyWith<$Res> {
  _$SettingsStateCopyWithImpl(this._self, this._then);

  final SettingsState _self;
  final $Res Function(SettingsState) _then;

/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? theme = null,Object? onboardingCompleted = null,Object? routeRecordingEnabled = null,Object? enableAlarmVibration = null,Object? enablePersistentNotification = null,Object? useOverlayAlarmFeature = null,Object? notificationDistanceThresholdKm = null,Object? isNotificationThresholdEnabled = null,Object? preferredUnitSystem = null,Object? alarmPlaybackDurationSeconds = null,Object? alarmSoundType = null,Object? alarmVibrationPattern = null,Object? alarmVibrationIntensities = null,}) {
  return _then(SettingsState(
theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as AppTheme,onboardingCompleted: null == onboardingCompleted ? _self.onboardingCompleted : onboardingCompleted // ignore: cast_nullable_to_non_nullable
as bool,routeRecordingEnabled: null == routeRecordingEnabled ? _self.routeRecordingEnabled : routeRecordingEnabled // ignore: cast_nullable_to_non_nullable
as bool,enableAlarmVibration: null == enableAlarmVibration ? _self.enableAlarmVibration : enableAlarmVibration // ignore: cast_nullable_to_non_nullable
as bool,enablePersistentNotification: null == enablePersistentNotification ? _self.enablePersistentNotification : enablePersistentNotification // ignore: cast_nullable_to_non_nullable
as bool,useOverlayAlarmFeature: null == useOverlayAlarmFeature ? _self.useOverlayAlarmFeature : useOverlayAlarmFeature // ignore: cast_nullable_to_non_nullable
as bool,notificationDistanceThresholdKm: null == notificationDistanceThresholdKm ? _self.notificationDistanceThresholdKm : notificationDistanceThresholdKm // ignore: cast_nullable_to_non_nullable
as double,isNotificationThresholdEnabled: null == isNotificationThresholdEnabled ? _self.isNotificationThresholdEnabled : isNotificationThresholdEnabled // ignore: cast_nullable_to_non_nullable
as bool,preferredUnitSystem: null == preferredUnitSystem ? _self.preferredUnitSystem : preferredUnitSystem // ignore: cast_nullable_to_non_nullable
as UnitSystem,alarmPlaybackDurationSeconds: null == alarmPlaybackDurationSeconds ? _self.alarmPlaybackDurationSeconds : alarmPlaybackDurationSeconds // ignore: cast_nullable_to_non_nullable
as int,alarmSoundType: null == alarmSoundType ? _self.alarmSoundType : alarmSoundType // ignore: cast_nullable_to_non_nullable
as AlarmSoundType,alarmVibrationPattern: null == alarmVibrationPattern ? _self.alarmVibrationPattern : alarmVibrationPattern // ignore: cast_nullable_to_non_nullable
as List<int>,alarmVibrationIntensities: null == alarmVibrationIntensities ? _self.alarmVibrationIntensities : alarmVibrationIntensities // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [SettingsState].
extension SettingsStatePatterns on SettingsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SettingsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SettingsState value)  $default,){
final _that = this;
switch (_that) {
case _SettingsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SettingsState value)?  $default,){
final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AppTheme theme,  bool onboardingCompleted,  bool routeRecordingEnabled,  bool enableAlarmVibration,  bool enablePersistentNotification,  bool useOverlayAlarmFeature,  double notificationDistanceThresholdKm,  bool isNotificationThresholdEnabled,  UnitSystem preferredUnitSystem,  int alarmPlaybackDurationSeconds,  AlarmSoundType alarmSoundType,  List<int> alarmVibrationPattern,  List<int> alarmVibrationIntensities)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
return $default(_that.theme,_that.onboardingCompleted,_that.routeRecordingEnabled,_that.enableAlarmVibration,_that.enablePersistentNotification,_that.useOverlayAlarmFeature,_that.notificationDistanceThresholdKm,_that.isNotificationThresholdEnabled,_that.preferredUnitSystem,_that.alarmPlaybackDurationSeconds,_that.alarmSoundType,_that.alarmVibrationPattern,_that.alarmVibrationIntensities);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AppTheme theme,  bool onboardingCompleted,  bool routeRecordingEnabled,  bool enableAlarmVibration,  bool enablePersistentNotification,  bool useOverlayAlarmFeature,  double notificationDistanceThresholdKm,  bool isNotificationThresholdEnabled,  UnitSystem preferredUnitSystem,  int alarmPlaybackDurationSeconds,  AlarmSoundType alarmSoundType,  List<int> alarmVibrationPattern,  List<int> alarmVibrationIntensities)  $default,) {final _that = this;
switch (_that) {
case _SettingsState():
return $default(_that.theme,_that.onboardingCompleted,_that.routeRecordingEnabled,_that.enableAlarmVibration,_that.enablePersistentNotification,_that.useOverlayAlarmFeature,_that.notificationDistanceThresholdKm,_that.isNotificationThresholdEnabled,_that.preferredUnitSystem,_that.alarmPlaybackDurationSeconds,_that.alarmSoundType,_that.alarmVibrationPattern,_that.alarmVibrationIntensities);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AppTheme theme,  bool onboardingCompleted,  bool routeRecordingEnabled,  bool enableAlarmVibration,  bool enablePersistentNotification,  bool useOverlayAlarmFeature,  double notificationDistanceThresholdKm,  bool isNotificationThresholdEnabled,  UnitSystem preferredUnitSystem,  int alarmPlaybackDurationSeconds,  AlarmSoundType alarmSoundType,  List<int> alarmVibrationPattern,  List<int> alarmVibrationIntensities)?  $default,) {final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
return $default(_that.theme,_that.onboardingCompleted,_that.routeRecordingEnabled,_that.enableAlarmVibration,_that.enablePersistentNotification,_that.useOverlayAlarmFeature,_that.notificationDistanceThresholdKm,_that.isNotificationThresholdEnabled,_that.preferredUnitSystem,_that.alarmPlaybackDurationSeconds,_that.alarmSoundType,_that.alarmVibrationPattern,_that.alarmVibrationIntensities);case _:
  return null;

}
}

}

/// @nodoc


class _SettingsState extends SettingsState {
  const _SettingsState({this.theme = AppTheme.system, this.onboardingCompleted = false, this.routeRecordingEnabled = false, this.enableAlarmVibration = true, this.enablePersistentNotification = true, this.useOverlayAlarmFeature = false, this.notificationDistanceThresholdKm = 5.0, this.isNotificationThresholdEnabled = false, this.preferredUnitSystem = UnitSystem.metric, this.alarmPlaybackDurationSeconds = 30, this.alarmSoundType = AlarmSoundType.ringtone,  List<int> alarmVibrationPattern = const <int>[0, 2000, 1000, 2000, 1000, 2000],  List<int> alarmVibrationIntensities = const <int>[255, 255, 0, 255, 0, 255]}): _alarmVibrationPattern = alarmVibrationPattern,_alarmVibrationIntensities = alarmVibrationIntensities,super._();
  

@override@JsonKey() final  AppTheme theme;
@override@JsonKey() final  bool onboardingCompleted;
@override@JsonKey() final  bool routeRecordingEnabled;
@override@JsonKey() final  bool enableAlarmVibration;
@override@JsonKey() final  bool enablePersistentNotification;
@override@JsonKey() final  bool useOverlayAlarmFeature;
@override@JsonKey() final  double notificationDistanceThresholdKm;
@override@JsonKey() final  bool isNotificationThresholdEnabled;
@override@JsonKey() final  UnitSystem preferredUnitSystem;
@override@JsonKey() final  int alarmPlaybackDurationSeconds;
@override@JsonKey() final  AlarmSoundType alarmSoundType;
 final  List<int> _alarmVibrationPattern;
@override@JsonKey() List<int> get alarmVibrationPattern {
  if (_alarmVibrationPattern is EqualUnmodifiableListView) return _alarmVibrationPattern;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_alarmVibrationPattern);
}

 final  List<int> _alarmVibrationIntensities;
@override@JsonKey() List<int> get alarmVibrationIntensities {
  if (_alarmVibrationIntensities is EqualUnmodifiableListView) return _alarmVibrationIntensities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_alarmVibrationIntensities);
}


/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SettingsStateCopyWith<_SettingsState> get copyWith => __$SettingsStateCopyWithImpl<_SettingsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SettingsState&&(identical(other.theme, theme) || other.theme == theme)&&(identical(other.onboardingCompleted, onboardingCompleted) || other.onboardingCompleted == onboardingCompleted)&&(identical(other.routeRecordingEnabled, routeRecordingEnabled) || other.routeRecordingEnabled == routeRecordingEnabled)&&(identical(other.enableAlarmVibration, enableAlarmVibration) || other.enableAlarmVibration == enableAlarmVibration)&&(identical(other.enablePersistentNotification, enablePersistentNotification) || other.enablePersistentNotification == enablePersistentNotification)&&(identical(other.useOverlayAlarmFeature, useOverlayAlarmFeature) || other.useOverlayAlarmFeature == useOverlayAlarmFeature)&&(identical(other.notificationDistanceThresholdKm, notificationDistanceThresholdKm) || other.notificationDistanceThresholdKm == notificationDistanceThresholdKm)&&(identical(other.isNotificationThresholdEnabled, isNotificationThresholdEnabled) || other.isNotificationThresholdEnabled == isNotificationThresholdEnabled)&&(identical(other.preferredUnitSystem, preferredUnitSystem) || other.preferredUnitSystem == preferredUnitSystem)&&(identical(other.alarmPlaybackDurationSeconds, alarmPlaybackDurationSeconds) || other.alarmPlaybackDurationSeconds == alarmPlaybackDurationSeconds)&&(identical(other.alarmSoundType, alarmSoundType) || other.alarmSoundType == alarmSoundType)&&const DeepCollectionEquality().equals(other.alarmVibrationPattern, _alarmVibrationPattern)&&const DeepCollectionEquality().equals(other.alarmVibrationIntensities, _alarmVibrationIntensities));
}


@override
int get hashCode {
    return Object.hash(runtimeType,theme,onboardingCompleted,routeRecordingEnabled,enableAlarmVibration,enablePersistentNotification,useOverlayAlarmFeature,notificationDistanceThresholdKm,isNotificationThresholdEnabled,preferredUnitSystem,alarmPlaybackDurationSeconds,alarmSoundType,const DeepCollectionEquality().hash(_alarmVibrationPattern),const DeepCollectionEquality().hash(_alarmVibrationIntensities));
}

@override
String toString() {
    return 'SettingsState(theme: $theme, onboardingCompleted: $onboardingCompleted, routeRecordingEnabled: $routeRecordingEnabled, enableAlarmVibration: $enableAlarmVibration, enablePersistentNotification: $enablePersistentNotification, useOverlayAlarmFeature: $useOverlayAlarmFeature, notificationDistanceThresholdKm: $notificationDistanceThresholdKm, isNotificationThresholdEnabled: $isNotificationThresholdEnabled, preferredUnitSystem: $preferredUnitSystem, alarmPlaybackDurationSeconds: $alarmPlaybackDurationSeconds, alarmSoundType: $alarmSoundType, alarmVibrationPattern: $alarmVibrationPattern, alarmVibrationIntensities: $alarmVibrationIntensities)';
}


}

/// @nodoc
abstract mixin class _$SettingsStateCopyWith<$Res> implements $SettingsStateCopyWith<$Res> {
  factory _$SettingsStateCopyWith(_SettingsState value, $Res Function(_SettingsState) _then) = __$SettingsStateCopyWithImpl;
@override @useResult
$Res call({
 AppTheme theme, bool onboardingCompleted, bool routeRecordingEnabled, bool enableAlarmVibration, bool enablePersistentNotification, bool useOverlayAlarmFeature, double notificationDistanceThresholdKm, bool isNotificationThresholdEnabled, UnitSystem preferredUnitSystem, int alarmPlaybackDurationSeconds, AlarmSoundType alarmSoundType, List<int> alarmVibrationPattern, List<int> alarmVibrationIntensities
});




}
/// @nodoc
class __$SettingsStateCopyWithImpl<$Res>
    implements _$SettingsStateCopyWith<$Res> {
  __$SettingsStateCopyWithImpl(this._self, this._then);

  final _SettingsState _self;
  final $Res Function(_SettingsState) _then;

/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? theme = null,Object? onboardingCompleted = null,Object? routeRecordingEnabled = null,Object? enableAlarmVibration = null,Object? enablePersistentNotification = null,Object? useOverlayAlarmFeature = null,Object? notificationDistanceThresholdKm = null,Object? isNotificationThresholdEnabled = null,Object? preferredUnitSystem = null,Object? alarmPlaybackDurationSeconds = null,Object? alarmSoundType = null,Object? alarmVibrationPattern = null,Object? alarmVibrationIntensities = null,}) {
  return _then(_SettingsState(
theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as AppTheme,onboardingCompleted: null == onboardingCompleted ? _self.onboardingCompleted : onboardingCompleted // ignore: cast_nullable_to_non_nullable
as bool,routeRecordingEnabled: null == routeRecordingEnabled ? _self.routeRecordingEnabled : routeRecordingEnabled // ignore: cast_nullable_to_non_nullable
as bool,enableAlarmVibration: null == enableAlarmVibration ? _self.enableAlarmVibration : enableAlarmVibration // ignore: cast_nullable_to_non_nullable
as bool,enablePersistentNotification: null == enablePersistentNotification ? _self.enablePersistentNotification : enablePersistentNotification // ignore: cast_nullable_to_non_nullable
as bool,useOverlayAlarmFeature: null == useOverlayAlarmFeature ? _self.useOverlayAlarmFeature : useOverlayAlarmFeature // ignore: cast_nullable_to_non_nullable
as bool,notificationDistanceThresholdKm: null == notificationDistanceThresholdKm ? _self.notificationDistanceThresholdKm : notificationDistanceThresholdKm // ignore: cast_nullable_to_non_nullable
as double,isNotificationThresholdEnabled: null == isNotificationThresholdEnabled ? _self.isNotificationThresholdEnabled : isNotificationThresholdEnabled // ignore: cast_nullable_to_non_nullable
as bool,preferredUnitSystem: null == preferredUnitSystem ? _self.preferredUnitSystem : preferredUnitSystem // ignore: cast_nullable_to_non_nullable
as UnitSystem,alarmPlaybackDurationSeconds: null == alarmPlaybackDurationSeconds ? _self.alarmPlaybackDurationSeconds : alarmPlaybackDurationSeconds // ignore: cast_nullable_to_non_nullable
as int,alarmSoundType: null == alarmSoundType ? _self.alarmSoundType : alarmSoundType // ignore: cast_nullable_to_non_nullable
as AlarmSoundType,alarmVibrationPattern: null == alarmVibrationPattern ? _self._alarmVibrationPattern : alarmVibrationPattern // ignore: cast_nullable_to_non_nullable
as List<int>,alarmVibrationIntensities: null == alarmVibrationIntensities ? _self._alarmVibrationIntensities : alarmVibrationIntensities // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}


}

// dart format on
