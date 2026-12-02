import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/beach_quiz.dart';
import '../services/beach_scope.dart';
import '../services/best_this_month.dart' show monthNames;
import '../services/navigation_requests.dart';
import '../widgets/beach_scene.dart';
import '../widgets/brand.dart';
import '../widgets/site_chrome.dart';
import '../widgets/tide_transition.dart';

/// "Find your beach": four quick questions, one per screen, then your top 3 beaches.
/// Opened from Home; it sits on top of the tabs with a Back button, like a beach page.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _step = 0; // 0–3 = questions, 4 = results
  Vibe? _vibe;
  Crew? _crew;
  int? _month;
  String? _place;

  void _answer(VoidCallback set) => setState(() {
    set();
    _step++;
  });

  void _restart() => setState(() {
    _step = 0;
    _vibe = _crew = _month = _place = null;
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().month;
    final Widget body = switch (_step) {
      0 => _Question(
        title: 'What kind of beach day?',
        options: [
          _Option(
            Icons.pool_rounded,
            'Calm swimming',
            'Gentle water, easy to wade in',
            Brand.lagoonTint,
            () => _answer(() => _vibe = Vibe.calm),
          ),
          _Option(
            Icons.surfing_rounded,
            'Waves & surfing',
            'Bring a board',
            Brand.coralTint,
            () => _answer(() => _vibe = Vibe.surf),
          ),
          _Option(
            Icons.scuba_diving_rounded,
            'Snorkeling',
            'Fish, reefs and clear water',
            Brand.sunTint,
            () => _answer(() => _vibe = Vibe.snorkel),
          ),
          _Option(
            Icons.attractions_rounded,
            'Boardwalk & food',
            'Lively, snacks, things to do',
            Brand.coralTint,
            () => _answer(() => _vibe = Vibe.boardwalk),
          ),
          _Option(
            Icons.self_improvement_rounded,
            'Quiet & natural',
            'Peace, space and nature',
            Brand.sandTint,
            () => _answer(() => _vibe = Vibe.quiet),
          ),
        ],
      ),
      1 => _Question(
        title: 'Who’s coming?',
        options: [
          _Option(Icons.person_rounded, 'Just me', null, Brand.sandTint, () => _answer(() => _crew = Crew.solo)),
          _Option(Icons.groups_rounded, 'Friends', null, Brand.sunTint, () => _answer(() => _crew = Crew.friends)),
          _Option(
            Icons.family_restroom_rounded,
            'Family with kids',
            null,
            Brand.lagoonTint,
            () => _answer(() => _crew = Crew.family),
          ),
        ],
      ),
      2 => _MonthQuestion(now: now, onPick: (m) => _answer(() => _month = m)),
      3 => _Question(
        title: 'Where in the world?',
        options: [
          for (final (place, icon) in [
            ('Anywhere', Icons.public_rounded),
            ('USA', Icons.flag_rounded),
            ('Caribbean & Latin America', Icons.beach_access_rounded),
            ('Europe', Icons.castle_rounded),
            ('Asia & Pacific', Icons.sailing_rounded),
            ('Africa & Indian Ocean', Icons.landscape_rounded),
          ])
            _Option(icon, place, null, Brand.lagoonTint, () => _answer(() => _place = place)),
        ],
      ),
      _ => _Results(
        matches: matchBeaches(
          BeachScope.of(context).beaches,
          QuizAnswers(vibe: _vibe!, crew: _crew!, month: _month!, place: _place!),
        ),
        month: _month!,
        onRestart: _restart,
      ),
    };

    return Title(
      title: 'Find your beach · Shore Thing',
      color: Brand.ink,
      child: Scaffold(
        body: Column(
          children: [
            TopBar(
              leading: _step > 0 && _step < 4
                  ? BarButton(icon: Icons.arrow_back_rounded, label: 'Back', onTap: () => setState(() => _step--))
                  : const HomeButton(),
              trailing: _step < 4 ? _Progress(step: _step) : null,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(key: ValueKey(_step), child: body),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "2 of 4" on a cream pill in the top bar.
class _Progress extends StatelessWidget {
  const _Progress({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: Brand.card(color: Brand.paper, shadow: 2, radius: 999),
    child: Text('${step + 1} of 4', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
  );
}

class _Option {
  const _Option(this.icon, this.label, this.detail, this.tint, this.onTap);
  final IconData icon;
  final String label;
  final String? detail;
  final Color tint;
  final VoidCallback onTap;
}

/// A question and its answers as big tappable rows.
class _Question extends StatelessWidget {
  const _Question({required this.title, required this.options});
  final String title;
  final List<_Option> options;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      PageWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Find your beach', style: Brand.eyebrow),
            const SizedBox(height: 4),
            Semantics(header: true, child: Text(title, style: Brand.title(30))),
            const SizedBox(height: 18),
            for (final o in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: o.onTap,
                    child: Ink(
                      padding: const EdgeInsets.all(14),
                      decoration: Brand.card(shadow: 2.5),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: o.tint, shape: BoxShape.circle),
                            child: Icon(o.icon, size: 24, color: Brand.ink),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(o.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                                if (o.detail != null)
                                  Text(o.detail!, style: const TextStyle(fontSize: 14, color: Brand.inkSoft)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Brand.inkSoft),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// "When are you going?": the 12 months as a grid, this month marked "Now".
class _MonthQuestion extends StatelessWidget {
  const _MonthQuestion({required this.now, required this.onPick});
  final int now;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      PageWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Find your beach', style: Brand.eyebrow),
            const SizedBox(height: 4),
            Semantics(header: true, child: Text('When are you going?', style: Brand.title(30))),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - 20) / 3;
                // Start from this month, so the next few months come first.
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < 12; i++) SizedBox(width: w, child: _monthTile((now - 1 + i) % 12 + 1, i == 0)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ],
  );

  Widget _monthTile(int m, bool current) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => onPick(m),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: Brand.card(color: current ? Brand.sunTint : Colors.white, shadow: 2.5, radius: 16),
        child: Column(
          children: [
            Text(monthNames[m - 1].substring(0, 3), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text(current ? 'Now' : ' ', style: const TextStyle(fontSize: 12.5, color: Brand.inkSoft)),
          ],
        ),
      ),
    ),
  );
}

/// Your top 3 beaches, with why each one fits.
class _Results extends StatelessWidget {
  const _Results({required this.matches, required this.month, required this.onRestart});
  final List<QuizMatch> matches;
  final int month;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final repo = BeachScope.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        PageWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Your beaches for ${monthNames[month - 1]}', style: Brand.eyebrow),
              const SizedBox(height: 4),
              Semantics(header: true, child: Text('Your top 3', style: Brand.title(30))),
              const SizedBox(height: 18),
              for (var i = 0; i < matches.length; i++) ...[
                _ResultCard(rank: i + 1, match: matches[i], place: repo.placeOf(matches[i].beach)),
                const SizedBox(height: 14),
              ],
              const SizedBox(height: 4),
              Center(
                child: TextButton.icon(
                  onPressed: onRestart,
                  icon: const Icon(Icons.refresh_rounded, color: Brand.ocean),
                  label: const Text(
                    'Take the quiz again',
                    style: TextStyle(fontWeight: FontWeight.w800, color: Brand.ocean, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.rank, required this.match, required this.place});
  final int rank;
  final QuizMatch match;
  final String place;

  @override
  Widget build(BuildContext context) {
    final b = match.beach;
    final photo = b.photos.isEmpty ? null : b.photos.first;
    return Container(
      decoration: Brand.card(shadow: 4, radius: 22),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photo != null)
                  Image.asset(photo.asset, fit: BoxFit.cover, cacheWidth: 900, excludeFromSemantics: true)
                else
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: 600,
                      child: BeachScene(palette: b.color, view: 2, label: b.name),
                    ),
                  ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: Brand.card(color: rank == 1 ? Brand.orange : Colors.white, shadow: 2, radius: 999),
                    child: Text(
                      rank == 1 ? 'Best match' : '#$rank',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                  ),
                ),
                // The photo's license asks for its credit wherever it's shown.
                if (photo != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      color: Colors.black.withValues(alpha: .35),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      child: Text(
                        photo.credit,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.name, style: Brand.title(22)),
                const SizedBox(height: 2),
                Text('${b.area} · $place', style: const TextStyle(fontSize: 14, color: Brand.inkSoft)),
                if (match.reasons.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final r in match.reasons)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Brand.lagoonTint, borderRadius: BorderRadius.circular(999)),
                          child: Text(r, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _pill(
                      'View beach',
                      Icons.arrow_forward_rounded,
                      dark: true,
                      onTap: () => openBeach(context, b.slug),
                    ),
                    _pill(
                      'Show on map',
                      Icons.map_outlined,
                      onTap: () {
                        mapRequests.value = MapRequest(beach: b.slug);
                        context.go('/map');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, IconData icon, {bool dark = false, required VoidCallback onTap}) => Material(
    color: Colors.transparent,
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: Brand.card(color: dark ? Brand.ink : Brand.lagoonTint, shadow: 0, radius: 999),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: dark ? Colors.white : Brand.ink),
            ),
            const SizedBox(width: 6),
            Icon(icon, size: 18, color: dark ? Colors.white : Brand.ink),
          ],
        ),
      ),
    ),
  );
}
