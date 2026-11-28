/// Single registry for the SharedPreferences keys that carry user data.
///
/// Keep these names stable: they are the address of existing installations'
/// data. The migration in `storage_schema.dart` reads the same constants.
library;

const String kSavedLocationsKey = 'saved_locations';
const String kActiveLocationTripKey = 'active_trip_created_at';
const String kTripHistoryKey = 'trip_history';
const String kActiveTripKey = 'active_trip';
