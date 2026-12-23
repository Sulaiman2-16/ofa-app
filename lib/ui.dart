// Building blocks shared by the screens: images, match rows, cards, loading.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart' as cm;
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'core.dart';
import 'screens.dart';

/* ---------- text ---------- */
const _tab = [FontFeature.tabularFigures()];
TextStyle disp(double size, {Color? color, FontWeight w = FontWeight.w700, double height = 1.45}) =>
    TextStyle(fontFamily: 'Alexandria', fontSize: size, fontWeight: w, color: color, height: height, fontFeatures: _tab);
TextStyle txt(double size, {Color? color, bool bold = false, double height = 1.45}) =>
    TextStyle(fontFamily: 'Plex', fontSize: size, fontWeight: bold ? FontWeight.w600 : FontWeight.w400, color: color, height: height, fontFeatures: _tab);

/* ---------- layout ---------- */
/// Side margin: 16 on phones, wider on tablets so the content stays readable.
double gutter(BuildContext c) => max(16, (MediaQuery.sizeOf(c).width - 760) / 2);

class Gut extends StatelessWidget {
  const Gut({super.key, required this.child, this.top = 0, this.bottom = 0});
  final Widget child;
  final double top, bottom;
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.fromLTRB(gutter(context), top, gutter(context), bottom), child: child);
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = EdgeInsets.zero});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final inner = Padding(padding: padding, child: child);
    return Material(
      color: Pal.of(context).surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? inner : InkWell(onTap: onTap, child: inner),
    );
  }
}

/// Children with a thin line between them.
class Lined extends StatelessWidget {
  const Lined(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, w) in children.indexed) ...[if (i > 0) Divider(height: 1, thickness: 1, color: Pal.of(context).line), w],
      ]);
}

void go(BuildContext c, Widget page) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => page));
Future<void> openUrl(Object? url) async {
  final u = Uri.tryParse(str(url));
  if (u == null || !(u.isScheme('https') || u.isScheme('http'))) return;
  try {
    await launchUrl(u, mode: LaunchMode.externalApplication);
  } catch (_) {/* no browser on this phone */}
}

bool isUrl(Object? v) => RegExp(r'^https?://', caseSensitive: false).hasMatch(str(v));

/* ---------- images: small copy, then the original, then a placeholder. All kept on the phone ---------- */
final _images = cm.CacheManager(cm.Config('ofaImages', stalePeriod: const Duration(days: 30), maxNrOfCacheObjects: 900));

final _direct = <String>{}; // domains that img.php does not copy
String _host(String u) => Uri.tryParse(u)?.host ?? '';
String _small(String u, int w) => Config.imageCache.isEmpty || _direct.contains(_host(u)) ? u : '${Config.imageCache}?w=$w&u=${Uri.encodeComponent(u)}';
int _logoWidth(double size) => size <= 64 ? 128 : 256;

class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, required this.w, this.width, this.height, this.fit = BoxFit.contain, this.align = Alignment.center, required this.fallback});
  final String url;
  final int w;
  final double? width, height;
  final BoxFit fit;
  final Alignment align;
  final Widget fallback;

  Widget _img(String u, Widget Function() onError, {VoidCallback? onLoad}) => CachedNetworkImage(
        imageUrl: u,
        cacheManager: _images,
        width: width,
        height: height,
        fit: fit,
        alignment: align,
        fadeInDuration: const Duration(milliseconds: 120),
        fadeOutDuration: Duration.zero,
        placeholder: (_, _) => SizedBox(width: width, height: height),
        errorWidget: (_, _, _) => onError(),
        imageBuilder: onLoad == null
            ? null
            : (_, provider) {
                onLoad();
                return Image(image: provider, width: width, height: height, fit: fit, alignment: align, gaplessPlayback: true);
              },
      );

  /// In a browser an <img> element is used when the image server does not allow direct reading.
  Widget _webImg(String u, Widget Function() onError) => Image.network(
        u,
        key: ValueKey(u),
        width: width,
        height: height,
        fit: fit,
        alignment: align,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) => onError(),
      );

  @override
  Widget build(BuildContext context) {
    if (!isUrl(url)) return fallback;
    final small = _small(url, w);
    if (kIsWeb) return _webImg(small, () => small == url ? fallback : _webImg(url, () => fallback));
    if (small == url) return _img(url, () => fallback);
    return _img(small, () => _img(url, () => fallback, onLoad: () => _direct.add(_host(url))));
  }
}

class Crest extends StatelessWidget {
  const Crest({super.key, required this.height});
  final double height;
  @override
  Widget build(BuildContext context) => Image.asset('assets/logo.png', height: height, width: height * .9, excludeFromSemantics: true, errorBuilder: (_, _, _) => SizedBox(height: height));
}

class TeamLogo extends StatelessWidget {
  const TeamLogo(this.team, this.size, {super.key, this.onWhite = false});
  final Json? team;
  final double size;
  final bool onWhite;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), n = nameOf(team).replaceFirst(RegExp(r'^(نادي\s+)?(ال)?'), '');
    final letter = n.isEmpty ? '?' : n.characters.take(ar ? 1 : 2).toString();
    return NetImage(
      str(team?['logo']),
      key: ValueKey('${team?['logo']}'),
      w: _logoWidth(size),
      width: size,
      height: size,
      fallback: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: onWhite ? Colors.white : p.sunk),
        child: Text(letter, textScaler: TextScaler.noScaling, style: disp(size * .4, w: FontWeight.w600, color: onWhite ? Pal.light.muted : p.muted, height: 1.2)),
      ),
    );
  }
}

class Disc extends StatelessWidget {
  const Disc(this.team, this.size, {super.key});
  final Json? team;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        child: TeamLogo(team, size - 24, onWhite: true),
      );
}

class CompLogo extends StatelessWidget {
  const CompLogo(this.comp, this.size, {super.key});
  final Json? comp;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .08),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
        child: NetImage(str(comp?['logo']), key: ValueKey('${comp?['logo']}'), w: _logoWidth(size), fallback: Icon(Icons.emoji_events_outlined, size: size * .55, color: Pal.light.muted)),
      );
}

class Photo extends StatelessWidget {
  const Photo(this.url, {super.key, this.size = 48});
  final Object? url;
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ClipOval(
      child: ColoredBox(
        color: p.sunk,
        child: SizedBox.square(
          dimension: size,
          child: NetImage(str(url), w: _logoWidth(size), width: size, height: size, fit: BoxFit.cover, align: Alignment.topCenter, fallback: Icon(Icons.person_outline, size: size * .5, color: p.muted)),
        ),
      ),
    );
  }
}

class NewsImage extends StatelessWidget {
  const NewsImage(this.item, {super.key, this.w = 640});
  final Json item;
  final int w;
  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Pal.of(context).sunk,
        child: SizedBox.expand(child: NetImage(str(item['image']), w: w, fit: BoxFit.cover, fallback: const Center(child: Opacity(opacity: .6, child: Crest(height: 48))))),
      );
}

/// Saves every club logo on the phone once a week.
Future<void> warmLogos() async {
  if (kIsWeb) return;
  final last = app.prefs?.getInt('warm') ?? 0, now = DateTime.now().millisecondsSinceEpoch;
  if (now - last < const Duration(days: 7).inMilliseconds) return;
  try {
    final urls = {for (final x in [...asList(await Api.get('teams')), ...app.competitions]) if (isUrl(x['logo'])) str(x['logo'])};
    await app.prefs?.setInt('warm', now);
    for (final u in urls) {
      try {
        await _images.getSingleFile(_small(u, 128));
      } catch (_) {/* shown from the original address later */}
    }
  } catch (_) {/* tried again next time */}
}

/* ---------- small pieces ---------- */
class Btn extends StatelessWidget {
  const Btn(this.label, {super.key, this.icon, this.onTap, this.color = Pal.red, this.wide = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final b = FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, minimumSize: const Size(120, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Flexible(child: Text(label, style: txt(15, bold: true, color: Colors.white))),
      ]),
    );
    return wide ? SizedBox(width: double.infinity, child: b) : b;
  }
}

PreferredSizeWidget topBar(BuildContext context, String title) {
  final p = Pal.of(context);
  return AppBar(
    backgroundColor: p.surface,
    surfaceTintColor: Colors.transparent,
    foregroundColor: p.ink,
    elevation: 0,
    scrolledUnderElevation: 0,
    toolbarHeight: 56,
    centerTitle: false,
    titleSpacing: Navigator.of(context).canPop() ? 0 : 16,
    shape: Border(bottom: BorderSide(color: p.line)),
    title: Text(title, style: disp(17, color: p.ink)),
  );
}

class Head extends StatelessWidget {
  const Head(this.title, {super.key, this.onAll});
  final String title;
  final VoidCallback? onAll;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 10),
      child: Row(children: [
        Expanded(child: Text(title, style: disp(18, color: p.ink))),
        if (onAll != null) InkWell(onTap: onAll, child: Padding(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4), child: Text(t('see_all'), style: txt(14, bold: true, color: p.brand)))),
      ]),
    );
  }
}

class Message extends StatelessWidget {
  const Message(this.icon, this.text, {super.key, this.onRetry});
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 56),
      child: Column(children: [
        Icon(icon, size: 36, color: p.muted),
        const SizedBox(height: 14),
        Text(text, textAlign: TextAlign.center, style: txt(15, color: p.muted)),
        if (onRetry != null) ...[const SizedBox(height: 18), Btn(t('retry'), onTap: onRetry)],
      ]),
    );
  }
}

class OfflineBar extends StatelessWidget {
  const OfflineBar({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    if (!app.offline) return const SizedBox.shrink();
    return Gut(
      top: 14,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(8)),
        child: Row(children: [Icon(Icons.cloud_off, size: 20, color: p.page), const SizedBox(width: 10), Expanded(child: Text(t('offline'), style: txt(14, color: p.page)))]),
      ),
    );
  }
}

/// Underlined tabs. `items` are translation keys.
class Tabs extends StatelessWidget {
  const Tabs(this.items, this.selected, this.onTap, {super.key});
  final List<String> items;
  final String selected;
  final ValueChanged<String> onTap;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Row(children: [
      for (final k in items)
        Expanded(
          child: Semantics(
            selected: k == selected,
            button: true,
            child: InkWell(
              onTap: () => onTap(k),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(border: Border(bottom: k == selected ? BorderSide(color: p.brand, width: 3) : BorderSide(color: p.line))),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(t(k), style: disp(14, w: k == selected ? FontWeight.w600 : FontWeight.w500, color: k == selected ? p.ink : p.muted))),
              ),
            ),
          ),
        ),
    ]);
  }
}

class Seg extends StatelessWidget {
  const Seg(this.items, this.selected, this.onTap, {super.key, this.color});
  final List<(String, String)> items;
  final String selected;
  final ValueChanged<String> onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: color ?? p.sunk, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        for (final (k, label) in items)
          Expanded(
            child: Semantics(
              selected: k == selected,
              button: true,
              child: Material(
                color: k == selected ? p.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => onTap(k),
                  child: SizedBox(height: 42, child: Center(child: Text(label, style: txt(14, bold: true, color: k == selected ? p.ink : p.muted)))),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/* ---------- loading ---------- */
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.count = 4, this.height = 92});
  final int count;
  final double height;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 1), lowerBound: .45)..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Gut(
        top: 16,
        child: FadeTransition(
          opacity: _c,
          child: Column(children: [
            for (var i = 0; i < widget.count; i++) Container(height: widget.height, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Pal.of(context).surface, borderRadius: BorderRadius.circular(12))),
          ]),
        ),
      );
}

/// Shows the saved answer at once, then the new one. Pull down to refresh; live matches refresh by themselves.
class Loader extends StatefulWidget {
  const Loader({super.key, required this.route, this.params = const {}, required this.builder, this.head = const [], this.foot = const [], this.skeleton = const Skeleton(), this.live, this.optional = false});
  final String route;
  final Map<String, String> params;
  final List<Widget> Function(BuildContext, Object?) builder;
  final List<Widget> head, foot;
  final Widget skeleton;
  final bool Function(Object?)? live;

  /// true = the page is useful without this answer, so a failure shows nothing
  final bool optional;
  @override
  State<Loader> createState() => _LoaderState();
}

class _LoaderState extends State<Loader> with WidgetsBindingObserver {
  Object? data;
  bool failed = false;
  Timer? timer;
  DateTime last = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    data = Api.peek(widget.route, widget.params);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && DateTime.now().difference(last).inSeconds > 60) _load();
  }

  Future<void> _load() async {
    timer?.cancel();
    last = DateTime.now();
    if (failed) setState(() => failed = false);
    try {
      final d = await Api.get(widget.route, widget.params);
      if (!mounted) return;
      if (data == null || jsonEncode(d) != jsonEncode(data)) setState(() => data = d);
    } catch (_) {
      if (mounted && data == null) setState(() => failed = true);
    }
    if (mounted) _plan();
  }

  void _plan() {
    timer?.cancel();
    if (data == null || !(widget.live?.call(data) ?? false)) return;
    final s = num0(setting('live_refresh', '30')).clamp(10, 600);
    timer = Timer(Duration(seconds: s), () {
      if (!mounted) return;
      // wait while this page is covered, in another tab or the app is in the background
      final shown = Visibility.of(context) && (ModalRoute.of(context)?.isCurrent ?? true) && WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
      shown ? _load() : _plan();
    });
  }

  @override
  Widget build(BuildContext context) {
    Pal.of(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.only(bottom: 28), physics: const AlwaysScrollableScrollPhysics(), children: [
        ...widget.head,
        if (data != null) ...widget.builder(context, data) else if (failed && !widget.optional) Message(Icons.cloud_off, t('error'), onRetry: _load) else widget.skeleton,
        ...widget.foot,
      ]),
    );
  }
}

/// Long lists: loads more while scrolling, and skips pages that hold only hidden matches.
class Paged extends StatefulWidget {
  const Paged({super.key, required this.route, required this.params, required this.builder, required this.empty, this.head = const [], this.keep});
  final String route;
  final Map<String, String> params;
  final List<Widget> Function(BuildContext, List<Json>) builder;
  final Widget empty;
  final List<Widget> head;
  final bool Function(Json)? keep;
  @override
  State<Paged> createState() => _PagedState();
}

class _PagedState extends State<Paged> {
  List<Json> raw = [];
  int page = 0, total = 0;
  bool busy = false, failed = false;

  Map<String, String> _params(int n) => {...widget.params, 'page': '$n'};
  List<Json> get items => widget.keep == null ? raw : raw.where(widget.keep!).toList();
  bool get more => page == 0 || raw.length < total;

  @override
  void initState() {
    super.initState();
    final saved = Api.peek(widget.route, _params(1));
    if (saved != null) _add(saved, reset: true);
    _next(reset: true);
  }

  void _add(Object? d, {bool reset = false}) {
    if (reset) raw = [];
    final list = asList(asMap(d)['items']), seen = {for (final x in raw) x['id']};
    raw = [...raw, ...list.where((x) => !seen.contains(x['id']))];
    total = list.isEmpty ? raw.length : num0(asMap(d)['total']);
  }

  Future<void> _next({bool reset = false}) async {
    if (busy) return;
    busy = true;
    if (failed) setState(() => failed = false);
    final had = reset ? 0 : items.length;
    var n = reset ? 0 : page;
    try {
      do {
        final d = await Api.get(widget.route, _params(n + 1));
        if (!mounted) return;
        _add(d, reset: reset && n == 0);
        page = ++n;
      } while (items.length < had + 6 && raw.length < total && n < 60);
    } catch (_) {
      failed = true;
    } finally {
      busy = false;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), list = items;
    final kids = [
      ...widget.head,
      const OfflineBar(),
      if (list.isNotEmpty) ...widget.builder(context, list),
      if (list.isEmpty && !failed && more) const Skeleton(),
      if (list.isEmpty && !failed && !more) widget.empty,
      if (list.isEmpty && failed) Message(Icons.cloud_off, t('error'), onRetry: () => _next(reset: page == 0)),
      if (list.isNotEmpty && failed)
        Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Center(child: Btn(t('retry'), onTap: _next)))
      else if (list.isNotEmpty && more)
        Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Center(child: SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 3, color: p.brand)))),
    ];
    return NotificationListener<ScrollNotification>(
      onNotification: (s) {
        if (page > 0 && more && !failed && s.metrics.axis == Axis.vertical && s.metrics.extentAfter < 600) _next();
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => _next(reset: true),
        child: ListView.builder(padding: const EdgeInsets.only(bottom: 28), physics: const AlwaysScrollableScrollPhysics(), itemCount: kids.length, itemBuilder: (_, i) => kids[i]),
      ),
    );
  }
}

/* ---------- matches ---------- */
class LiveTag extends StatelessWidget {
  const LiveTag(this.m, {super.key});
  final Json m;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: Pal.live, borderRadius: BorderRadius.circular(4)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox.square(dimension: 6, child: DecoratedBox(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
          const SizedBox(width: 6),
          Text(m['status'] == 'halftime' ? t('ht') : (str(m['minute']).isEmpty ? t('live') : str(m['minute'])), style: txt(12, bold: true, color: Colors.white)),
        ]),
      );
}

class MatchRow extends StatelessWidget {
  const MatchRow(this.m, {super.key});
  final Json m;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), pen = penalties(m), off = isOff(m);
    final home = asMap(m['home']), away = asMap(m['away']);
    Text label(Json o, TextAlign a) => Text(nameOf(o).isEmpty ? '-' : nameOf(o), textAlign: a, style: txt(14, bold: true, color: p.ink, height: 1.35));
    return InkWell(
      onTap: () => go(context, MatchPage(num0(m['id']), title: nameOf(asMap(m['competition'])))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(children: [
          Expanded(child: Row(children: [Expanded(child: label(home, TextAlign.end)), const SizedBox(width: 10), TeamLogo(home, 34)])),
          SizedBox(
            width: 86,
            child: Column(children: [
              if (hasScore(m))
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${num0(m['home_score'])}', style: disp(18, color: p.ink)),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('-', style: disp(16, color: p.muted))),
                  Text('${num0(m['away_score'])}', style: disp(18, color: p.ink)),
                ])
              else
                Text(fmtTime(dt(m['kickoff'])), style: disp(16, w: FontWeight.w600, color: off ? p.muted : p.ink).copyWith(decoration: off ? TextDecoration.lineThrough : null)),
              if (isLive(m)) LiveTag(m),
              if (off) Text(t(str(m['status'])), style: txt(12, color: p.muted)),
              if (pen != null) Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final s in ['(', '${pen.$1}', ' - ', '${pen.$2}', ')']) Text(s, style: txt(12, color: p.muted))]),
            ]),
          ),
          Expanded(child: Row(children: [TeamLogo(away, 34), const SizedBox(width: 10), Expanded(child: label(away, TextAlign.start))])),
        ]),
      ),
    );
  }
}

/// Matches under a day heading, one panel per competition (or per round inside a competition).
List<Widget> fixtures(BuildContext context, List<Json> items, {bool byComp = true}) {
  final p = Pal.of(context), days = <String, Map<String, List<Json>>>{};
  for (final m in items) {
    final key = byComp ? str(asMap(m['competition'])['id']) : roundOf(m);
    ((days[fmtDay(dt(m['kickoff']))] ??= {})[key] ??= []).add(m);
  }
  return [
    for (final d in days.entries) ...[
      Padding(padding: const EdgeInsets.only(top: 22, bottom: 10), child: Text(d.key.isEmpty ? '-' : d.key, style: disp(14, w: FontWeight.w600, color: p.ink))),
      for (final rows in d.value.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            child: Lined([
              if (byComp || roundOf(rows.first).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(children: [
                    if (byComp) ...[CompLogo(asMap(rows.first['competition']), 26), const SizedBox(width: 10)],
                    Expanded(child: Text(byComp ? nameOf(asMap(rows.first['competition'])) : roundOf(rows.first), style: txt(14, bold: true, color: p.ink))),
                  ]),
                ),
              for (final m in rows) MatchRow(m),
            ]),
          ),
        ),
    ],
  ];
}

/// The curved stripes of the OFA crest.
class Stripes extends CustomPainter {
  const Stripes(this.dir);
  final TextDirection dir;
  static const _s = [
    [118, 62, 190, 18, 300, 30, 372, 96, 300, 58, 200, 52, 118, 62],
    [66, 128, 140, 58, 290, 62, 392, 168, 290, 108, 160, 104, 52, 160],
    [34, 208, 110, 122, 280, 126, 398, 246, 290, 176, 140, 172, 36, 250],
    [44, 296, 120, 208, 270, 214, 370, 306, 270, 252, 150, 256, 66, 334],
    [100, 366, 150, 306, 250, 304, 322, 352, 250, 334, 180, 348, 140, 384],
  ];
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height * 1.5 / 400, path = Path();
    for (final s in _s) {
      final v = [for (final x in s) x.toDouble()];
      path
        ..moveTo(v[0], v[1])
        ..cubicTo(v[2], v[3], v[4], v[5], v[6], v[7])
        ..cubicTo(v[8], v[9], v[10], v[11], v[12], v[13])
        ..close();
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(dir == TextDirection.rtl ? -size.width * .08 : size.width * 1.08 - 400 * k, -size.height * .18)
      ..scale(k)
      ..drawPath(path, Paint()..color = Colors.white.withValues(alpha: .13))
      ..restore();
  }

  @override
  bool shouldRepaint(Stripes old) => old.dir != dir;
}

class ColorHero extends StatelessWidget {
  const ColorHero({super.key, required this.color, required this.child, this.onTap});
  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: color,
        child: InkWell(onTap: onTap, child: CustomPaint(painter: Stripes(Directionality.of(context)), child: child)),
      );
}

/// Big coloured match block. With `label` it opens the match (home page).
class MatchHero extends StatelessWidget {
  const MatchHero(this.m, {super.key, this.label, this.below});
  final Json m;
  final String? label;
  final Widget? below;
  @override
  Widget build(BuildContext context) {
    Pal.of(context);
    final comp = asMap(m['competition']), k = dt(m['kickoff']), pen = penalties(m), link = label != null;
    const white = Colors.white;
    Widget team(Json o) {
      final box = Column(children: [Disc(o, 84), const SizedBox(height: 10), Text(nameOf(o).isEmpty ? '-' : nameOf(o), textAlign: TextAlign.center, style: disp(14, w: FontWeight.w600, color: white))]);
      return Expanded(child: link || o.isEmpty ? box : GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => go(context, TeamPage(num0(o['id']))), child: box));
    }

    return ColorHero(
      color: compColor(comp),
      onTap: link ? () => go(context, MatchPage(num0(m['id']), title: nameOf(comp))) : null,
      child: Gut(
        top: 18,
        bottom: 24,
        child: Column(children: [
          if (link)
            Row(children: [
              CompLogo(comp, 30),
              const SizedBox(width: 10),
              Expanded(child: Text(nameOf(comp), maxLines: 1, overflow: TextOverflow.ellipsis, style: txt(14, bold: true, color: white))),
              const SizedBox(width: 10),
              Text(label!, style: txt(14, color: white)),
            ])
          else
            Text([roundOf(m), if (hasScore(m)) fmtDay(k)].where((s) => s.isNotEmpty).join(ar ? '، ' : ', '), style: txt(14, color: white)),
          const SizedBox(height: 20),
          Row(children: [
            team(asMap(m['home'])),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 116),
              child: Column(children: [
                if (hasScore(m))
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('${num0(m['home_score'])}', style: disp(46, color: white, height: 1.2)),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('-', style: disp(28, w: FontWeight.w500, color: Colors.white70))),
                    Text('${num0(m['away_score'])}', style: disp(46, color: white, height: 1.2)),
                  ])
                else
                  Text(fmtTime(k), style: disp(36, color: white, height: 1.2)),
                const SizedBox(height: 8),
                if (pen != null) Row(mainAxisSize: MainAxisSize.min, children: [for (final s in ['${t('pens')} ', '${pen.$1}', ' - ', '${pen.$2}']) Text(s, style: txt(13, bold: true, color: white))]),
                isLive(m) ? LiveTag(m) : Text(m['status'] == 'finished' ? t('ft') : (isOff(m) ? t(str(m['status'])) : fmtDay(k)), textAlign: TextAlign.center, style: txt(14, color: white)),
              ]),
            ),
            team(asMap(m['away'])),
          ]),
          if (str(m['venue']).isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.location_on_outlined, size: 17, color: white), const SizedBox(width: 5), Flexible(child: Text(str(m['venue']), style: txt(14, color: white)))]),
          ],
          ?below,
        ]),
      ),
    );
  }
}

/// Coloured title of a competition or a club.
class TitleHero extends StatelessWidget {
  const TitleHero({super.key, required this.color, required this.picture, required this.title, this.sub = ''});
  final Color color;
  final Widget picture;
  final String title, sub;
  @override
  Widget build(BuildContext context) => ColorHero(
        color: color,
        child: Gut(
          top: 22,
          bottom: 22,
          child: Row(children: [
            picture,
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: disp(20, color: Colors.white)), if (sub.isNotEmpty) Text(sub, style: txt(14, color: Colors.white))])),
          ]),
        ),
      );
}

/* ---------- news ---------- */
class NewsLead extends StatelessWidget {
  const NewsLead(this.n, {super.key});
  final Json n;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Panel(
      onTap: () => go(context, ArticlePage(num0(n['id']))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(aspectRatio: 1.6, child: NewsImage(n, w: 1200)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titleOf(n), style: disp(17, color: p.ink, height: 1.6)),
            const SizedBox(height: 6),
            Text(fmtShort(dt(n['published_at'])), style: txt(14, color: p.muted)),
          ]),
        ),
      ]),
    );
  }
}

class NewsRow extends StatelessWidget {
  const NewsRow(this.n, {super.key});
  final Json n;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return InkWell(
      onTap: () => go(context, ArticlePage(num0(n['id']))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 112, height: 84, child: NewsImage(n))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titleOf(n), maxLines: 2, overflow: TextOverflow.ellipsis, style: disp(14, w: FontWeight.w600, color: p.ink, height: 1.6)),
              const SizedBox(height: 5),
              Row(children: [
                if (str(n['video_url']).isNotEmpty) ...[Icon(Icons.play_circle_outline, size: 16, color: p.muted), const SizedBox(width: 5)],
                Text(fmtShort(dt(n['published_at'])), style: txt(12, color: p.muted)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/* ---------- polls ---------- */
class PollCard extends StatefulWidget {
  const PollCard(this.poll, {super.key});
  final Json poll;
  @override
  State<PollCard> createState() => _PollCardState();
}

class _PollCardState extends State<PollCard> {
  late Json poll = widget.poll;
  bool busy = false;

  @override
  void didUpdateWidget(PollCard old) {
    super.didUpdateWidget(old);
    if (jsonEncode(old.poll) != jsonEncode(widget.poll)) poll = widget.poll;
  }

  Future<void> _vote(Object? option) async {
    setState(() => busy = true);
    var text = t('voted');
    try {
      final d = asMap(await Api.post('vote', {'poll_id': num0(poll['id']), 'option_id': num0(option)}));
      if (d.isNotEmpty) poll = d;
    } catch (e) {
      text = e is ApiError ? e.message : t('error');
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text, style: txt(14, bold: true, color: Pal.of(context).page)), backgroundColor: Pal.of(context).ink, behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), voted = poll['voted_option'] != null;
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(questionOf(poll), style: disp(15, w: FontWeight.w600, color: p.ink, height: 1.6)),
        const SizedBox(height: 12),
        for (final o in asList(poll['options']))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: p.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: voted && num0(poll['voted_option']) == num0(o['id']) ? p.brand : p.line)),
              child: InkWell(
                onTap: voted || busy ? null : () => _vote(o['id']),
                child: Stack(children: [
                  if (voted) Positioned.fill(child: FractionallySizedBox(alignment: AlignmentDirectional.centerStart, widthFactor: (num0(o['percent']) / 100).clamp(0, 1).toDouble(), child: ColoredBox(color: p.sunk))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    child: Row(children: [Expanded(child: Text(labelOf(o), style: txt(14, bold: true, color: p.ink))), if (voted) Text('${num0(o['percent'])}%', style: txt(14, bold: true, color: p.ink))]),
                  ),
                ]),
              ),
            ),
          ),
        if (voted) Text('${num0(poll['total'])} ${t('votes')}', style: txt(14, color: p.muted)),
      ]),
    );
  }
}
