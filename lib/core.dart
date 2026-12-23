// Settings, app state, translations, dates and match rules. Same rules as js/core.js in the web app.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Config {
  static const apiUrl = 'https://app.ol-cards.com/api/index.php';

  /// Must match 'app_key' in the backend app/config.php.
  static const appKey = 'ofa-650484f2afadbb0561a1b83646aa38c1';

  /// Small WebP copies of logos and photos (img.php of the web app). '' = original images only.
  static const imageCache = 'https://app.ol-cards.com/web/img.php';

  /// An unplayed match leaves "Upcoming" this long after kick-off, unless it is live.
  static const hidePastAfter = Duration(minutes: 150);
  static const version = '2.0.0';
}

typedef Json = Map<String, dynamic>;

/* ---------- the API may send numbers as text and empty objects as lists ---------- */
Json asMap(Object? v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Json> asList(Object? v) => v is List ? [for (final x in v) if (x is Map) Map<String, dynamic>.from(x)] : <Json>[];
String str(Object? v) => v == null ? '' : '$v';
int num0(Object? v) => v is num ? v.round() : (double.tryParse(str(v)) ?? 0).round();
bool yes(Object? v) => v == true || num0(v) > 0;

class AppState extends ChangeNotifier {
  String lang = 'ar';
  ThemeMode theme = ThemeMode.system;
  Json settings = {};
  List<Json> competitions = [];
  bool offline = false;
  String deviceId = '';
  SharedPreferences? prefs; // null when the phone storage cannot be read: the app still opens

  Future<void> init() async {
    try {
      prefs = await SharedPreferences.getInstance().timeout(const Duration(seconds: 4));
    } catch (_) {/* default settings */}
    lang = prefs?.getString('lang') == 'en' ? 'en' : 'ar';
    theme = ThemeMode.values.asNameMap()[prefs?.getString('theme')] ?? ThemeMode.system;
    deviceId = prefs?.getString('device') ?? '';
    if (deviceId.isEmpty) {
      final r = Random.secure();
      deviceId = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      prefs?.setString('device', deviceId);
    }
  }

  void setLang(String v) {
    lang = v;
    prefs?.setString('lang', v);
    notifyListeners();
  }

  void setTheme(ThemeMode v) {
    theme = v;
    prefs?.setString('theme', v.name);
    notifyListeners();
  }

  void setOffline(bool v) {
    if (offline == v) return;
    offline = v;
    notifyListeners();
  }

  void bootstrap(Object? d) {
    final m = asMap(d);
    settings = asMap(m['settings']);
    competitions = asList(m['competitions']);
    notifyListeners();
  }
}

final app = AppState();
bool get ar => app.lang == 'ar';
String setting(String k, [String d = '']) => str(app.settings[k]).isEmpty ? d : str(app.settings[k]);

/// Rebuilds every screen when the language, the theme or the settings change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState super.notifier, required super.child});
  static void watch(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>();
}

/* ---------- colours, taken from the OFA crest ---------- */
class Pal {
  const Pal(this.page, this.surface, this.sunk, this.ink, this.muted, this.line, this.brand, this.pitch, this.bronze);
  final Color page, surface, sunk, ink, muted, line, brand, pitch, bronze;
  static const light = Pal(Color(0xFFEEF0F3), Color(0xFFFFFFFF), Color(0xFFF3F5F7), Color(0xFF171B22), Color(0xFF5D6572), Color(0xFFDFE3E8), Color(0xFFB3152B), Color(0xFF147D3A), Color(0xFFA4703E));
  static const dark = Pal(Color(0xFF0E1115), Color(0xFF181C22), Color(0xFF21262E), Color(0xFFEEF1F5), Color(0xFF9AA3B0), Color(0xFF2C323B), Color(0xFFFF6B79), Color(0xFF4AC979), Color(0xFFD4A472));
  static const red = Color(0xFFB3152B), live = Color(0xFFD3122D), green = Color(0xFF147D3A);
  static Pal of(BuildContext c) {
    AppScope.watch(c);
    return Theme.of(c).brightness == Brightness.dark ? dark : light;
  }
}

/// Competition colour, darkened until white text is readable on it.
Color compColor(Json? c) {
  final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(str(c?['color']));
  final v = int.parse(m?.group(1) ?? 'B3152B', radix: 16);
  var r = (v >> 16 & 255).toDouble(), g = (v >> 8 & 255).toDouble(), b = (v & 255).toDouble();
  Color out() => Color.fromARGB(255, r.round(), g.round(), b.round());
  for (var i = 0; i < 30 && 1.05 / (out().computeLuminance() + .05) < 5.2; i++) {
    r *= .95;
    g *= .95;
    b *= .95;
  }
  return out();
}

/* ---------- translations: Arabic, English ---------- */
const _t = <String, List<String>>{
  'home': ['الرئيسية', 'Home'], 'matches': ['المباريات', 'Matches'], 'standings': ['الترتيب', 'Standings'], 'news': ['الأخبار', 'News'], 'more': ['المزيد', 'More'],
  'live': ['مباشر', 'Live'], 'live_now': ['مباشر الآن', 'Live now'], 'upcoming': ['القادمة', 'Upcoming'], 'results': ['النتائج', 'Results'],
  'next_match': ['المباراة القادمة', 'Next match'], 'latest_news': ['آخر الأخبار', 'Latest news'], 'see_all': ['عرض الكل', 'See all'],
  'events': ['الأحداث', 'Events'], 'lineups': ['التشكيلة', 'Line-ups'], 'info': ['معلومات', 'Info'], 'subs': ['البدلاء', 'Substitutes'],
  'no_events': ['لا توجد أحداث بعد', 'No events yet'], 'no_lineups': ['لم تُعلن التشكيلة بعد', 'Line-ups not announced yet'],
  'no_upcoming': ['لا توجد مباريات قادمة', 'No upcoming matches'], 'no_results': ['لا توجد نتائج بعد', 'No results yet'],
  'no_news': ['لا توجد أخبار', 'No news'], 'no_table': ['لا يوجد ترتيب لهذه البطولة بعد', 'No table for this competition yet'],
  'no_scorers': ['لا يوجد هدافون بعد', 'No goalscorers yet'], 'no_teams': ['لا توجد فرق', 'No teams'],
  'no_squad': ['لم تُضف قائمة اللاعبين بعد', 'Squad not added yet'], 'no_polls': ['لا يوجد تصويت حالياً', 'No polls right now'],
  'error': ['تعذر تحميل البيانات. تحقق من الاتصال ثم أعد المحاولة.', 'Could not load data. Check your connection, then retry.'], 'retry': ['إعادة المحاولة', 'Retry'],
  'offline': ['أنت غير متصل. هذه آخر بيانات محفوظة.', 'You are offline. This is the last saved data.'],
  'venue': ['الملعب', 'Venue'], 'referee': ['الحكم', 'Referee'], 'date': ['التاريخ', 'Date'], 'time': ['الوقت', 'Time'], 'round': ['الجولة', 'Round'],
  'tv': ['القناة الناقلة', 'TV channel'], 'attendance': ['الحضور', 'Attendance'], 'competition': ['البطولة', 'Competition'],
  'watch_live': ['شاهد البث المباشر', 'Watch live'], 'highlights': ['ملخص المباراة', 'Highlights'], 'tickets': ['التذاكر', 'Tickets'], 'h2h': ['المواجهات السابقة', 'Head to head'],
  'table': ['الجدول', 'Table'], 'scorers': ['الهدافون', 'Scorers'], 'goals': ['الأهداف', 'Goals'], 'team': ['الفريق', 'Team'],
  'p': ['لعب', 'P'], 'w': ['ف', 'W'], 'd': ['ت', 'D'], 'l': ['خ', 'L'], 'gd': ['+/-', 'GD'], 'pts': ['نقاط', 'Pts'],
  'teams': ['الفرق', 'Teams'], 'squad': ['اللاعبون', 'Squad'], 'polls': ['التصويت', 'Polls'], 'votes': ['صوت', 'votes'], 'voted': ['تم تسجيل تصويتك', 'Vote recorded'],
  'about': ['عن الاتحاد', 'About OFA'], 'website': ['الموقع الرسمي', 'Official website'], 'privacy': ['سياسة الخصوصية', 'Privacy policy'],
  'language': ['اللغة', 'Language'], 'theme': ['المظهر', 'Appearance'], 'theme_system': ['تلقائي', 'Auto'], 'theme_light': ['فاتح', 'Light'], 'theme_dark': ['داكن', 'Dark'],
  'follow_us': ['تابعنا', 'Follow us'], 'version': ['الإصدار', 'Version'], 'maintenance': ['التطبيق تحت الصيانة', 'Down for maintenance'],
  'ht': ['استراحة', 'Half-time'], 'ft': ['انتهت', 'Full time'], 'postponed': ['مؤجلة', 'Postponed'], 'cancelled': ['ملغاة', 'Cancelled'],
  'today': ['اليوم', 'Today'], 'tomorrow': ['غداً', 'Tomorrow'], 'yesterday': ['أمس', 'Yesterday'], 'pens': ['ركلات الترجيح', 'Penalties'],
  'goal': ['هدف', 'Goal'], 'penalty_goal': ['ركلة جزاء', 'Penalty'], 'own_goal': ['هدف عكسي', 'Own goal'], 'missed_penalty': ['ركلة جزاء ضائعة', 'Missed penalty'],
  'yellow': ['بطاقة صفراء', 'Yellow card'], 'second_yellow': ['إنذار ثانٍ', 'Second yellow'], 'red': ['بطاقة حمراء', 'Red card'], 'sub': ['تبديل', 'Substitution'], 'var': ['تقنية الفيديو', 'VAR'],
  'GK': ['حراس المرمى', 'Goalkeepers'], 'DF': ['المدافعون', 'Defenders'], 'MF': ['لاعبو الوسط', 'Midfielders'], 'FW': ['المهاجمون', 'Forwards'], 'CO': ['الجهاز الفني', 'Staff'], 'other': ['اللاعبون', 'Players'],
  'founded': ['التأسيس', 'Founded'], 'watch_video': ['مشاهدة الفيديو', 'Watch video'],
  'app_name': ['الاتحاد العماني لكرة القدم', 'Oman Football Association'],
  'all_matches': ['كل المباريات', 'All matches'], 'all_comps': ['جميع البطولات', 'Every competition'],
};
String t(String k) => _t[k]?[ar ? 0 : 1] ?? k;

String _pick(Json? o, String key) {
  final a = str(o?['${key}_ar']), e = str(o?['${key}_en']);
  return ar ? (a.isEmpty ? e : a) : (e.isEmpty ? a : e);
}

String nameOf(Json? o) => _pick(o, 'name');
String titleOf(Json? o) => _pick(o, 'title');
String bodyOf(Json? o) => _pick(o, 'body');
String labelOf(Json? o) => _pick(o, 'label');
String questionOf(Json? o) => _pick(o, 'question');
String appName() => setting(ar ? 'app_name_ar' : 'app_name_en', t('app_name'));

/* ---------- dates ---------- */
const _months = [
  ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'],
  ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
];
const _days = [
  ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'],
  ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
];
DateTime? dt(Object? s) => DateTime.tryParse(str(s))?.toLocal();
String fmtTime(DateTime? d) => d == null ? '--:--' : '${'${d.hour}'.padLeft(2, '0')}:${'${d.minute}'.padLeft(2, '0')}';
String fmtDay(DateTime? d, {bool relative = true}) {
  if (d == null) return '';
  final now = DateTime.now(), i = ar ? 0 : 1;
  final diff = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  if (relative && diff.abs() <= 1) return t(const ['yesterday', 'today', 'tomorrow'][diff + 1]);
  final day = '${_days[i][d.weekday - 1]}${ar ? '،' : ''} ${d.day} ${_months[i][d.month - 1]}';
  return d.year == now.year ? day : '$day ${d.year}';
}

String fmtShort(DateTime? d) => d == null ? '' : '${d.day} ${_months[ar ? 0 : 1][d.month - 1]} ${d.year}';

/* ---------- match rules ---------- */
bool isLive(Json m) => m['status'] == 'live' || m['status'] == 'halftime';
bool isOff(Json m) => m['status'] == 'postponed' || m['status'] == 'cancelled';
bool hasScore(Json m) => (isLive(m) || m['status'] == 'finished') && m['home_score'] != null && m['away_score'] != null;

/// The API keeps old games as "upcoming" until someone enters the result: hide them.
bool isUpcoming(Json m, {DateTime? now}) {
  if (isLive(m)) return true;
  if (m['status'] == 'finished') return false;
  final k = dt(m['kickoff']);
  return k == null || k.add(Config.hidePastAfter).isAfter(now ?? DateTime.now());
}

/// Upcoming matches only, earliest first. Matches with the same time keep the order of the API.
List<Json> upcomingOnly(List<Json> list) {
  final far = DateTime(9999), items = list.where((m) => isUpcoming(m)).toList().indexed.toList();
  items.sort((a, b) {
    final c = (dt(a.$2['kickoff']) ?? far).compareTo(dt(b.$2['kickoff']) ?? far);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final x in items) x.$2];
}

/// Imported events arrive as 45+676 / 90+5311: minute + extra is then the match clock in
/// seconds (45+676 = 721 s = 12'). Real stoppage time never reaches 30 minutes.
String eventMinute(Json e) {
  final m = num0(e['minute']), x = num0(e['extra']);
  if (x > 30) return "${(m + x) ~/ 60}'";
  return x > 0 ? "$m+$x'" : "$m'";
}

String roundOf(Json m) => str(m['round_name']).isNotEmpty ? str(m['round_name']) : (yes(m['round']) ? '${t('round')} ${m['round']}' : '');
(int, int)? penalties(Json m) {
  final h = num0(m['home_penalty']), a = num0(m['away_penalty']);
  return hasScore(m) && (h > 0 || a > 0) ? (h, a) : null;
}
