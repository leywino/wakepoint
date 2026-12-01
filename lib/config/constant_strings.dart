const String appName = 'WakePoint';

const String labelUnknownLocation = 'Unknown Location';
const String labelCurrentLocation = 'Current Location';
const String labelAddLocation = 'Add Location';
const String labelEditLocation = 'Edit Location';
const String titleRenameLocation = 'Rename Location';
const String labelNameLocation = 'Name this Location';
const String labelLocationName = 'Location Name';

const String labelSearch = 'Search';
const String labelManualEntry = 'Manual Entry';
const String labelFetching = 'Fetching...';
const String hintUseCurrentLocation = 'Use Current Location';
const String hintPasteCoordinates = 'Paste or enter coordinates (lat,lng)';
const String hintEnterPlace = 'Enter a city or place';
const String hintLocationNameExample = 'e.g., Office, Gym, Home';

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

const String titleSelectTheme = 'Select App Theme';
const String titleConfirmDeletion = 'Confirm Deletion';
String msgConfirmDeleteSelected(int count) =>
    'Are you sure you want to delete $count selected location(s)?';

const String btnCancel = 'Cancel';
const String btnSave = 'Save';
const String btnDelete = 'Delete';
const String btnApply = 'Apply';
const String btnRename = 'Rename';
const String btnOpenSettings = 'Open Settings';

const String labelNotTracking = 'Not Tracking';
const String labelDistance = 'Distance:';
const String msgNoAlarms =
    'There are no alarms, please add a location using the button below.';
const String msgStopTrackingFirst = 'Please stop tracking before selecting';

const String permLocation = 'Location Permission';
const String permNotification = 'Notification Permission';
const String permBattery = 'Battery Optimization';
const String permOverlay = 'Overlay Permission';
const String permActivity = 'Activity Recognition';
String msgPermissionExplanation(String name) =>
    'To enable $name, please open settings and grant the required permission.';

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

const String labelGranted = 'Granted';
const String btnGrant = 'Grant';

const String sectionSettings = 'Settings';
const String sectionGeneral = 'General';
const String sectionTracking = 'Tracking';
const String sectionAlarm = 'Alarm Settings';
const String sectionNotifications = 'Notifications';
const String sectionPermissions = 'Permissions';
const String sectionHistory = 'History';
const String sectionData = 'Data';
const String sectionAbout = 'About';

const String labelTheme = 'Theme';
const String valSystemDefault = 'System Default';
const String valLightMode = 'Light Mode';
const String valDarkMode = 'Dark Mode';

const String labelUnitSystem = 'Units';
const String labelMetric = 'Metric (meters, kilometers)';
const String labelImperial = 'Imperial (yards, miles)';

const String labelTrackingRadius = 'Alert distance';
const String labelSelectRadius = 'Select Alarm Radius';
const String labelMeters = 'meters';
const String labelVibration = 'Vibration';
const String labelUseOverlayAlarm = 'Use Overlay Alarm';
const String msgOverlayRequired =
    'Show the alarm over other apps and the lock screen.';

const String labelTrackingAccuracy = 'Tracking Accuracy';
const String valHighAccuracy = 'High Accuracy';
const String valBalanced = 'Balanced';
const String valBatterySaving = 'Battery Saving';
String msgInvalidAccuracy(String value) => 'Invalid accuracy value: $value';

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
    'Optional. Lets the alarm open over the lock screen when Android allows it. '
    'A high-priority notification is still posted without this access.';
const String msgRemoveDestinationsActiveTripAndHistory =
    'Remove destinations, active trip and history';
const String msgBatteryNeededForPersistence =
    'Optional. Requests an exemption so Android is less likely to stop '
    'background monitoring.';
const String labelAlarmSound = 'Sound for Alarm';
const String valRingtone = 'Ringtone';
const String valAlarm = 'Alarm';



const String kNotificationTrackingText = 'Tracking location in background...';
const String kNotificationAlarmChannelId = 'wakepoint_alarm';
const String kNotificationTrackingChannelId = 'wakepoint_tracking';

const String kLogInitialPositionFailed = 'Failed to get initial position:';
const String kLogOverlayAlarmFailed = 'Overlay alarm failed:';
const String kLogDistanceAboveThreshold =
    'Distance (%s m) is above notification threshold (%r m). Not sending update.';
const String kReachedLocationPrefix = 'Reached ';
const String msgLocationNotFound = 'Error: Location to edit not found.';
const String msgLocationUpdated = 'Location updated succesfully.';
const String msgLocationNotVerified = 'Could not verify current location.';
const String msgLocationAdded = 'Location added succesfully.';

const String kMethodChannelTone = 'com.leywin.wakepoint/tone';

const String buttonDismiss = 'Dismiss';
const String kAppVersion = '1.0.0';

// Home screen strings
const String btnAddDestination = 'Add destination';
const String btnKeep = 'Keep';
const String btnOpenSettingsLink = 'Open settings';
const String titleRenameDestination = 'Rename destination';
const String btnSaveName = 'Save name';
const String btnRetry = 'Retry';
const String btnTryAgain = 'Try again';

// Trip history strings
const String eyebrowDestinations = 'Destinations';
const String titleChooseDestinations = 'Choose destinations';
const String titleYourDestinations = 'Your destinations';
const String subtitleSelectMorePlaces = 'Select more places or use an action below.';
const String subtitleTapToChooseTrip = 'Tap to choose a trip · Long press to manage';
const String emptyStateTitle = 'No destinations yet';
const String emptyStateMessage =
    'Add your stop to get a wake up alert when you arrive.';
const String statusIdle = 'Idle';
const String statusReady = 'Ready';
const String statusTracking = 'Tracking';
const String statusApproaching = 'Approaching';
const String statusArrived = 'Arrived';
const String titlePlanATrip = 'Plan a trip';
const String subtitleStartTrip =
    'Start the trip when you head out. The alarm rings as you arrive.';
const String subtitlePickSavedStop = 'Pick a saved stop below to start tracking.';
const String eyebrowNextStop = 'Next stop';
const String subtitleAlarmRinging =
    'Your alarm is ringing at the destination.';
const String subtitleYouAreClose =
    'You are close. The alarm is about to ring.';
const String subtitleTrackingYourTrip = 'Tracking your trip';

// Trip history strings
const String eyebrowYourJourneys = 'Your journeys';
const String labelClearFilters = 'Clear filters';
const String labelDeleteTrip = 'Delete trip';
const String popupDeleteTrip = 'Delete trip';

// Data management strings
const String eyebrowYourData = 'Your data';
const String eyebrowExport = 'Export';
const String titleCreateABackup = 'Create a backup';
const String eyebrowRestore = 'Restore';
const String titleImportABackup = 'Import a backup';
const String labelExportJSONBackup = 'Export JSON backup';
const String labelImportBackup = 'Import backup';
const String titleIncludeRecordedRoutes = 'Include recorded routes';
const String buttonCancel = 'Cancel';
const String buttonReplace = 'Replace';
const String buttonMerge = 'Merge';
const String msgImportValidates = 'Import validates the complete file before writing anything. Duplicates are skipped by default; replacing existing data is an explicit choice.';

// Onboarding strings
const String labelSkip = 'Skip';
const String labelBack = 'Back';

const String labelSuggested = 'Suggested';
const String labelCustom = 'Custom';
const String labelCopy = 'Copy';
const String labelSaveChanges = 'Save changes';
const String labelSaveDestination = 'Save destination';
const String textFindingAddress = 'Finding address…';
const String textTapMapSearch = 'Tap the map or search to set the destination.';
const String textSearchingPlaces = 'Searching places…';
const String textNoMatches = 'No matches';
const String textTryStreetCityPlusCode = 'Try a street, city, coordinates or Plus Code.';

/// Google Places text search endpoint (Google Maps flavour).
const String baseUrlGoogle = 'https://places.googleapis.com';
const String googlePlacesSearchEndpoint = '$baseUrlGoogle/v1/places:searchText';

/// Do not send a search request for one-character input.
const int kMinimumSearchQueryLength = 2;
const String textNoPositionSelected = 'No position selected';

// Alarm screen strings
const String labelAlarmRinging = 'Alarm ringing';
const String labelSnooze5Min = 'Snooze 5 min';
const String labelSnooze10Min = 'Snooze 10 min';

// Trip detail strings (dynamic labels/values are handled separately)

// Permission screen strings
const String eyebrowStep1 = 'Step 1';
const String eyebrowRecommended = 'Recommended';

// Settings strings (sections already exist, adding specific ones)
const String titleClearAllData = 'Clear all data?';
const String buttonCancelClear = 'Cancel';
const String buttonClearData = 'Clear data';
const String titleFullScreenAlarmAccess = 'Full-screen alarm access';
const String titleTripHistoryInSettings = 'Trip history';
const String titleRecordRouteBreadcrumbs = 'Record route breadcrumbs';
const String titleDataAndBackup = 'Data & backup';
const String titleWakePointInSettings = 'WakePoint';
const String titleDiagnosticsInSettings = 'Diagnostics';
const String titleAboutWakePoint = 'About WakePoint';
const String subtitleVersion = 'Version $kAppVersion';
const String msgClearAllDataConfirmation =
    'This removes every saved destination, the active trip and all recorded trip history. Your settings are kept. This cannot be undone.';
const String buttonClose = 'Close';

// Diagnostics strings
const String titleDiagnostics = 'Diagnostics';
const String titleTestArrivalAlert = 'Test arrival alert';
const String titleRefreshCapabilities = 'Refresh capabilities and registration';
const String titleShareDiagnosticLog = 'Share diagnostic log';
const String titleClearDiagnosticsLogs = 'Clear diagnostics logs';
const String messageMapTilesOffline = 'Map tiles offline';
const String buttonRetry = 'Retry';
