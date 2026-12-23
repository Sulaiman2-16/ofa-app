import 'package:flutter_test/flutter_test.dart';
import 'package:ofa/core.dart';

void main() {
  final now = DateTime(2026, 12, 23, 9);
  Json match(DateTime kickoff, [String status = 'scheduled']) => {'kickoff': kickoff.toIso8601String(), 'status': status};

  test('matches whose date has passed are not upcoming', () {
    expect(isUpcoming(match(DateTime(2026, 12, 18, 15, 25)), now: now), false);
    expect(isUpcoming(match(DateTime(2026, 12, 22, 16, 45)), now: now), false);
    expect(isUpcoming(match(DateTime(2026, 12, 24, 16, 40)), now: now), true);
    expect(isUpcoming(match(DateTime(2026, 12, 23, 8)), now: now), true);
    expect(isUpcoming(match(DateTime(2026, 12, 18), 'live'), now: now), true);
  });

  test('event minutes imported as seconds are corrected', () {
    expect(eventMinute({'minute': 45, 'extra': 676}), "12'");
    expect(eventMinute({'minute': 90, 'extra': 5311}), "90'");
    expect(eventMinute({'minute': 90, 'extra': 4}), "90+4'");
    expect(eventMinute({'minute': '63', 'extra': null}), "63'");
  });

  test('scores sent as text still work', () {
    final m = {'status': 'finished', 'home_score': '2', 'away_score': 2, 'home_penalty': '4', 'away_penalty': 3};
    expect(hasScore(m), true);
    expect(penalties(m), (4, 3));
  });
}
