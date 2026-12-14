import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/beach.dart';
import '../widgets/brand.dart';

/// Opens Apple Maps with directions to a beach. Only the beach's own coordinates go in
/// the link; Apple Maps works out the route from wherever you are, on your phone.
/// (On the web it opens Apple's maps website in a new tab.)
Future<void> openDirections(Beach b) async {
  final uri = Uri.https('maps.apple.com', '/', {'daddr': '${b.lat},${b.lon}', 'q': b.name});
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// A pill-shaped "Directions" button. [onDark]: white pill for use on photos or dark cards.
class DirectionsButton extends StatelessWidget {
  const DirectionsButton({super.key, required this.beach, this.onDark = false, this.small = false});
  final Beach beach;
  final bool onDark;
  final bool small;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Directions to ${beach.name} in Apple Maps',
    excludeSemantics: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => openDirections(beach),
        child: Ink(
          padding: EdgeInsets.symmetric(horizontal: small ? 12 : 16, vertical: small ? 7 : 10),
          decoration: Brand.card(color: onDark ? Colors.white : Brand.lagoonTint, shadow: onDark ? 2 : 0, radius: 999),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_rounded, size: small ? 16 : 18, color: onDark ? const Color(0xFF2E8C99) : Brand.ocean),
              const SizedBox(width: 5),
              Text(
                'Directions',
                style: TextStyle(
                  fontSize: small ? 13.5 : 15,
                  fontWeight: FontWeight.w800,
                  color: onDark ? Brand.onAccent : Brand.ink, // white pill: dark text, day and night
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
