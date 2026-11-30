import 'dart:math' as math;

import '../models/beach.dart';
import '../models/month_conditions.dart';

/// "Best in December": beaches whose typical weather this month is the most beach-like.
///
/// Uses each beach's 10-year monthly averages (from tool/fetch_climate.py), so the list
/// changes on the 1st of every month. Warm water counts most; rain, and air that is too
/// hot or too cool, count against a beach. At most 2 picks per region, so the list
/// doesn't fill up with one part of the world.
List<({Beach beach, MonthConditions month})> bestThisMonth(List<Beach> all, DateTime now, {int count = 8}) {
  final i = now.month - 1;
  double score(MonthConditions m) =>
      m.waterF - m.rainIn * 1.5 - math.max(0, m.airF - 90) * 2 - math.max(0, 78 - m.airF) * 2;
  final ranked = [
    for (final b in all)
      if (b.monthly.length == 12) (beach: b, month: b.monthly[i]),
  ]..sort((a, b) => score(b.month).compareTo(score(a.month)));
  final picks = <({Beach beach, MonthConditions month})>[];
  final perRegion = <String, int>{};
  for (final p in ranked) {
    if (picks.length == count) break;
    if ((perRegion[p.beach.region] ?? 0) >= 2) continue;
    picks.add(p);
    perRegion[p.beach.region] = (perRegion[p.beach.region] ?? 0) + 1;
  }
  return picks;
}

/// Plain-words rain for a month: "Dry", "Some rain" or "Rainy".
String rainWords(double inches) => inches < 2.5 ? 'Dry' : (inches < 5 ? 'Some rain' : 'Rainy');

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
