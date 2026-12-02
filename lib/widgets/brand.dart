import 'package:flutter/material.dart';

/// Shore Thing's look: "cabana stripes". Colours, the headline font, and soft rounded cards.
///
/// The user picked this direction (Nov 2026) from the samples page: a striped umbrella awning
/// across the top, pool-tile teal, mango orange and friendly rounded type. Cards are rounded with soft shadows and no outlines (the
/// old thick-outline, hard-shadow style made every screen feel boxy and generated).
class Brand {
  /// Night colours on? Set by the app from the Settings choice (or the iPhone's own
  /// Dark Mode when the choice is "Automatic"); the whole app redraws when it changes.
  static bool dark = false;

  // Colours: (day, night). Every screen reads these, so switching [dark] repaints everything.
  static Color get ink => dark ? const Color(0xFFEFE9DC) : const Color(0xFF23302F); // text
  static Color get inkSoft => dark ? const Color(0xFFA9B5B2) : const Color(0xFF5E6B69); // secondary text
  static Color get ocean => dark ? const Color(0xFF4DB3BE) : const Color(0xFF2E8C99); // brand teal
  static const orange = Color(0xFFF2A541); // mango: selected chips, flags, counts (same day and night)
  static const yellow = Color(0xFFFFD166); // sun: highlights like the selected name tag
  static Color get paper => dark ? const Color(0xFF11201F) : const Color(0xFFF7F3EA); // page background
  static Color get surface => dark ? const Color(0xFF1B2D2C) : Colors.white; // cards, tab bar, chips
  static Color get teal => dark ? const Color(0xFF2B403F) : const Color(0xFFD5ECEC); // dividers, quiet fills
  static Color get sand => dark ? const Color(0xFFCDB47E) : const Color(0xFFEFD9A7); // map land
  static Color get sandDark => dark ? const Color(0xFF9C8452) : const Color(0xFFC9A86A);

  /// Text and icons on an [ink]-filled button (white by day, dark by night).
  static Color get onInk => dark ? const Color(0xFF11201F) : Colors.white;

  /// Text on orange or yellow: always dark, so it stays readable at night too.
  static const onAccent = Color(0xFF23302F);

  /// Lines and details drawn on the map and the sandcastles: always dark ink.
  static const mapInk = Color(0xFF23302F);

  // Soft tints for icon bubbles and highlighted cards.
  static Color get sunTint => dark ? const Color(0xFF3B3421) : const Color(0xFFFFF0CC);
  static Color get lagoonTint => dark ? const Color(0xFF1F3C3E) : const Color(0xFFDDF1F2);
  static Color get coralTint => dark ? const Color(0xFF3E2F20) : const Color(0xFFFDE6CC);
  static Color get sandTint => dark ? const Color(0xFF2F2B22) : const Color(0xFFF3EAD6);

  /// Map water: the same teal as the awning, so the striped top bar and the sea
  /// read as one piece (picked by the user Nov 30 2026 over a lighter sea). Deeper at night.
  static Color get water => dark ? const Color(0xFF1D5A62) : const Color(0xFF2E8C99);

  /// Awning stripes: teal and cream (the cream is softer at night).
  static Color get awningTeal => const Color(0xFF2E8C99);
  static Color get awningCream => dark ? const Color(0xFFD9D1C0) : const Color(0xFFFDFBF6);

  /// Bundled Plus Jakarta Sans (SIL Open Font License): one clean font for all text.
  static const font = 'PlusJakartaSans';

  /// Headings use the same font, extra bold.
  static const display = font;

  /// Bundled DejaVu Sans supplies symbols Liberation Sans lacks (✳ ↗ ☀ ☂ ⚑),
  /// so iPhones don't swap in colourful emoji.
  static const fontFallback = ['DejaVuSans'];

  /// Phones get the compact layout below this width (same as the CSS breakpoint).
  static const phoneBreakpoint = 760.0;
  static bool isPhone(BuildContext c) => MediaQuery.sizeOf(c).width <= phoneBreakpoint;

  /// Heading at [size]: page titles ~34, section titles ~24, card titles ~20.
  static TextStyle title(double size, {Color? color}) => TextStyle(
        fontFamily: display,
        fontSize: size,
        height: 1.15,
        letterSpacing: -.4,
        color: color ?? ink,
        fontWeight: FontWeight.w800,
      );

  /// Rounded card with a soft shadow and no outline.
  /// [shadow] sets how lifted it looks (0 = flat); [radius] the corner rounding.
  static BoxDecoration card({Color? color, double shadow = 4, double radius = 18}) => BoxDecoration(
    color: color ?? surface,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: shadow > 0
        ? [
            BoxShadow(color: Colors.black.withValues(alpha: dark ? .35 : .07), blurRadius: shadow * 4, offset: Offset(0, shadow)),
            BoxShadow(color: Colors.black.withValues(alpha: dark ? .2 : .04), blurRadius: 2, offset: const Offset(0, 1)),
          ]
        : null,
  );

  /// Older name for [card], kept so existing screens keep working. [border] is ignored
  /// (no more outlines); a [radius] of 0 means the standard rounding.
  static BoxDecoration chunky({Color? color, double shadow = 4, double radius = 0, double border = 0}) =>
      card(color: color, shadow: shadow, radius: radius > 0 ? radius : 18);

  static ThemeData theme() => ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    fontFamily: font,
    fontFamilyFallback: fontFallback,
    scaffoldBackgroundColor: paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ocean,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: ink,
      surface: paper,
    ),
    textTheme: const TextTheme().apply(bodyColor: ink, displayColor: ink),
    textSelectionTheme: TextSelectionThemeData(cursorColor: ink),
  );

  /// Small label above a title (sentence case, not shouty capitals).
  static TextStyle get eyebrow => TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: inkSoft);
}

/// Content column: max 1100px wide, centred, 16px side gutter.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child, this.vertical = 20});
  final Widget child;
  final double vertical;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1132),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: vertical),
        child: child,
      ),
    ),
  );
}

/// Link-style text with the underline drawn as a thin line below the text.
/// (TextDecoration.underline sits too close to the letters on iPhone.)
class UnderlinedText extends StatelessWidget {
  const UnderlinedText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: 2),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: Brand.ink, width: 1.5)),
    ),
    child: Text(text, style: style),
  );
}
