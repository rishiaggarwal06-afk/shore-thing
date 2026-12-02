import 'dart:math' as math;

import '../models/beach.dart';

/// "Find your beach": four questions, then each beach gets points for how well it fits.
/// Uses only what's already in the app (tags, amenities, monthly averages), nothing online.

enum Vibe { calm, surf, snorkel, boardwalk, quiet }

enum Crew { solo, friends, family }

/// "Where?" choices and the regions each one covers (null = anywhere).
const quizPlaces = <String, Set<String>?>{
  'Anywhere': null,
  'USA': {'jersey-shore', 'florida', 'hawaii', 'california'},
  'Caribbean & Latin America': {'caribbean', 'brazil'},
  'Europe': {'iberia', 'mediterranean'},
  'Asia & Pacific': {'southeast-asia', 'australia'},
  'Africa & Indian Ocean': {'south-africa', 'seychelles'},
};

class QuizAnswers {
  const QuizAnswers({required this.vibe, required this.crew, required this.month, required this.place});
  final Vibe vibe;
  final Crew crew;
  final int month; // 1–12
  final String place; // a key of [quizPlaces]
}

/// One result: the beach, its score, and the short reasons shown on the result card.
typedef QuizMatch = ({Beach beach, double score, List<String> reasons});

const _monthShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// The best [count] beaches for these answers, best first.
List<QuizMatch> matchBeaches(List<Beach> all, QuizAnswers a, {int count = 3}) {
  final regions = quizPlaces[a.place];
  final scored = <QuizMatch>[];
  for (final b in all) {
    if (regions != null && !regions.contains(b.region)) continue;
    var score = 0.0;
    final reasons = <String>[];

    // 1. The kind of day: the biggest factor.
    switch (a.vibe) {
      case Vibe.calm:
        if (b.tags.contains('Calm swimming')) {
          score += 6;
          reasons.add('Calm water');
        }
      case Vibe.surf:
        if (b.tags.contains('Surf spots')) {
          score += 6;
          reasons.add('Surf spot');
        }
      case Vibe.snorkel:
        if (b.tags.contains('Snorkeling')) {
          score += 6;
          reasons.add('Great snorkeling');
        }
      case Vibe.boardwalk:
        if (b.tags.contains('Boardwalk fun')) {
          score += 6;
          reasons.add('Boardwalk fun');
        }
        if (b.shacksFood) score += 2;
      case Vibe.quiet:
        if (b.tags.contains('Quiet escapes')) {
          score += 6;
          reasons.add('Quiet escape');
        } else if (b.tags.contains('Nature & wildlife')) {
          score += 4;
          reasons.add('Nature & wildlife');
        }
    }

    // 2. Who's coming.
    switch (a.crew) {
      case Crew.family:
        if (b.familyFriendly) {
          score += 3;
          reasons.add('Family friendly');
        }
        if (b.lifeguards == 'Yes') score += 2;
      case Crew.friends:
        if (b.shacksFood) {
          score += 2;
          reasons.add('Food & drinks');
        }
        if (b.tags.contains('Boardwalk fun')) score += 1;
      case Crew.solo:
        if (b.tags.contains('Quiet escapes')) score += 1;
    }

    // 3. The month: warm water and little rain win.
    if (b.monthly.length == 12) {
      final m = b.monthly[a.month - 1];
      score += ((m.waterF - 62) / 3).clamp(0, 6);
      if (m.airF >= 75 && m.airF <= 90) score += 2;
      score -= math.min(m.rainIn, 10) * .4;
      if (m.waterF >= 75) reasons.add('Water ${m.waterF}°F in ${_monthShort[a.month - 1]}');
      if (m.rainIn < 2.5) reasons.add('Usually dry then');
    }

    scored.add((beach: b, score: score, reasons: reasons.take(3).toList()));
  }
  scored.sort((x, y) => y.score.compareTo(x.score));
  return scored.take(count).toList();
}
