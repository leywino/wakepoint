//  App Info
const String appName = 'WakePoint';

//  Location Labels
const String labelUnknownLocation = 'Unknown Location';
const String labelCurrentLocation = 'Current Location';
const String labelAddLocation = 'Add Location';
const String labelEditLocation = 'Edit Location';
const String titleRenameLocation = 'Rename Location';
const String labelNameLocation = 'Name this Location';
const String labelLocationName = 'Location Name';

//  Input Labels & Hints
const String labelSearch = 'Search';
const String labelManualEntry = 'Manual Entry';
const String labelFetching = 'Fetching...';
const String hintUseCurrentLocation = 'Use Current Location';
const String hintPasteCoordinates = 'Paste or enter coordinates (lat,lng)';
const String hintEnterPlace = 'Enter a city or place';
const String hintLocationNameExample = 'e.g., Office, Gym, Home';

//  Alarm UI Text
const String labelSetAlarm = 'Set Alarm';
const String btnStopAlarm = 'Stop Alarm';
const String titleWakePointAlert = 'WakePoint Alert!';
const String msgYouAreNear = 'You are near ';
const String btnDismissAlarm = 'Dismiss Alarm';
const String msgAlreadyWithinRadius =
    "You're already within the destination radius.";
const String msgWakeUpNearStop = 'Wake up! You’re near your stop!';
const String msgFetchingLocation = 'Fetching your location...';
const String msgUnableToFetch = 'Fetching your location...';
const String labelAlarmDuration = 'Alarm Duration';
const String valPlayUntilDismissed = 'Until dismissed';
const String alarmDurationLabelDismissed = 'Until dismissed';
const String alarmDurationLabel15s = '15 seconds';
const String alarmDurationLabel30s = '30 seconds';
const String alarmDurationLabel60s = '60 seconds';
const String alarmDurationLabel90s = '90 seconds';

//  Dialogs & Alerts
const String titleSelectTheme = 'Select App Theme';
const String titleConfirmDeletion = 'Confirm Deletion';
String msgConfirmDeleteSelected(int count) =>
    'Are you sure you want to delete $count selected location(s)?';

//  General Actions (Buttons)
const String btnCancel = 'Cancel';
const String btnSave = 'Save';
const String btnDelete = 'Delete';
const String btnApply = 'Apply';
const String btnRename = 'Rename';
const String btnOpenSettings = 'Open Settings';

//  Tracking Status Messages
const String labelNotTracking = 'Not Tracking';
const String labelDistance = 'Distance:';
const String msgNoAlarms =
    'There are no alarms, please add a location using the button below.';
const String msgStopTrackingFirst = 'Please stop tracking before selecting';

//  Permissions
const String permLocation = 'Location Permission';
const String permNotification = 'Notification Permission';
const String permBattery = 'Battery Optimization';
const String permOverlay = 'Overlay Permission';
const String permActivity = 'Activity Recognition';
String msgPermissionExplanation(String name) =>
    'To enable $name, please open settings and grant the required permission.';

//  Setup Onboarding
const String titleWelcome = 'Welcome!';
const String msgGrantPermissions =
    "Let's grant a few permissions to get things working. You can change them later in settings.";
const String labelRequired = 'Required';
const String msgLocationRequired =
    'Allow precise location and “all the time” access so WakePoint can detect your destination while the app is asleep.';
const String msgLocationRequiredIos =
    'Allow location access, then choose Always so iOS can wake WakePoint when you reach your stop. iOS may only offer “While Using” at first; change it in Settings if needed.';
const String msgNotificationRequired =
    'For alerts and notifications, please grant the Notification Permission.';
const String msgActivityRequired =
    'Reduces battery usage by pausing GPS when you stop moving.';
const String labelOptional = 'Optional but Recommended';
const String msgBatteryRecommended =
    'Background Battery Usage to prevent app interruptions.';
const String msgPreventInterruption =
    'Prevent app interruptions by allowing Background Battery Usage.';
const String msgOverlayRecommended =
    'Show alerts over lock screen by allowing Overlay Permission.';
const String btnGetStarted = 'Get Started';

//  Permissions UI
const String labelGranted = 'Granted';
const String btnGrant = 'Grant';

//  Settings Sections
const String sectionSettings = 'Settings';
const String sectionGeneral = 'General';
const String sectionTracking = 'Tracking';
const String sectionAlarm = 'Alarm Settings';
const String sectionNotifications = 'Notifications';
const String sectionPermissions = 'Permissions';
const String sectionHistory = 'History';
const String sectionData = 'Data';
const String sectionAbout = 'About';

//  Theme
const String labelTheme = 'Theme';
const String valSystemDefault = 'System Default';
const String valLightMode = 'Light Mode';
const String valDarkMode = 'Dark Mode';

//  Units
const String labelUnitSystem = 'Units';
const String labelMetric = 'Metric (meters, kilometers)';
const String labelImperial = 'Imperial (yards, miles)';

//  Tracking Configuration
const String labelTrackingRadius = 'Alert distance';
const String labelSelectRadius = 'Select Alarm Radius';
const String labelMeters = 'meters';
const String labelVibration = 'Vibration';
const String labelUseOverlayAlarm = 'Use Overlay Alarm';
const String msgOverlayRequired =
    'Show the alarm over other apps and the lock screen.';

//  Accuracy
const String labelTrackingAccuracy = 'Tracking Accuracy';
const String valHighAccuracy = 'High Accuracy';
const String valBalanced = 'Balanced';
const String valBatterySaving = 'Battery Saving';
String msgInvalidAccuracy(String value) => 'Invalid accuracy value: $value';

//  Notification Settings
const String labelNotifyWhenNearby = 'Approach alert';
const String labelNotificationRadius = 'Notification Range';
const String descNotifyWhenNearby =
    'Receive a notification before you reach your destination.';
const String descNotificationRadius =
    'How far from your destination the approach notification is triggered.';
const String labelPersistentNotification = 'Ongoing trip notification';
const String descEnablePersistent =
    'Show a notification while WakePoint is monitoring your destination.';
const String msgOverlayNeededForAlerts =
    'Required to show alerts over the lock screen.';
const String msgBatteryNeededForPersistence =
    'Required to prevent the app from being stopped by the system.';
const String labelAlarmSound = 'Sound for Alarm';
const String valRingtone = 'Ringtone';
const String valAlarm = 'Alarm';

//  Location Provider Notifications

// const String kNotificationTrackingTitle = "Tracking Active";
const String kNotificationTrackingText = 'Tracking location in background...';
const String kNotificationAlarmChannelId = 'wakepoint_alarm';
const String kNotificationTrackingChannelId = 'wakepoint_tracking';

//  Location Provider Toasts/Messages
const String kLogInitialPositionFailed = 'Failed to get initial position:';
const String kLogOverlayAlarmFailed = 'Overlay alarm failed:';
const String kLogDistanceAboveThreshold =
    'Distance (%s m) is above notification threshold (%r m). Not sending update.';
const String kReachedLocationPrefix = 'Reached ';
const String msgLocationNotFound = 'Error: Location to edit not found.';
const String msgLocationUpdated = 'Location updated succesfully.';
const String msgLocationNotVerified = 'Could not verify current location.';
const String msgLocationAdded = 'Location added succesfully.';

//  Method Channel
const String kMethodChannelAlarm = 'com.leywin.wakepoint/alarm';
const String kMethodChannelTone = 'com.leywin.wakepoint/tone';

//  APIs
const String baseUrlOla = 'https://api.olamaps.io';
const String endpointAutocomplete = '$baseUrlOla/places/v1/autocomplete';
const String baseUrlGoogle = 'https://places.googleapis.com';
const String googlePlacesSearchEndpoint = '$baseUrlGoogle/v1/places:searchText';
