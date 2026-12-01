/// Destination search result.
abstract class Place {
  String get name;
  String get address;
  double get latitude;
  double get longitude;

  /// Google Places rating, when the provider supplies one.
  double? get rating => null;
}
