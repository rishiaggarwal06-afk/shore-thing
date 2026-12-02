import 'package:flutter/foundation.dart';

/// Messages from one tab to another.
///
/// The Home tab uses these to say "open the map showing snorkeling beaches" or
/// "open search with the keyboard up". The Map and Search tabs listen and act on them
/// when they appear. (Keeping it out of the web address keeps addresses clean: just /map.)
class MapRequest {
  const MapRequest({this.filter, this.region, this.beach});

  /// Label of a filter chip to switch on, e.g. "Snorkeling".
  final String? filter;

  /// Region id to fly to, e.g. "florida".
  final String? region;

  /// Beach slug to fly to and open its card ("Surprise me", "Show on map").
  final String? beach;
}

/// The latest request for the Map tab (null once the map has handled it).
final mapRequests = ValueNotifier<MapRequest?>(null);

/// Goes up by one each time something asks the Search tab to put the cursor in the box.
final searchFocusRequests = ValueNotifier<int>(0);
