// One widget per screen, in the same order as the web app.
import 'package:flutter/material.dart';

import 'core.dart';
import 'ui.dart';

const _goals = {'goal', 'penalty_goal', 'own_goal'};
Widget _surface(BuildContext c, Widget child) => ColoredBox(color: Pal.of(c).surface, child: Gut(child: child));
Widget? _link(Object? url, IconData icon, String label, {Color color = Pal.red}) => isUrl(url) ? Padding(padding: const EdgeInsets.only(top: 10), child: Btn(label, icon: icon, color: color, wide: true, onTap: () => openUrl(url))) : null;

/* ================= home ================= */
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.openTab});
  final ValueChanged<int> openTab;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String tab = 'upcoming';

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
        centerTitle: false,
        titleSpacing: 16,
        shape: Border(bottom: BorderSide(color: p.line)),
        title: Row(children: [const Crest(height: 40), const SizedBox(width: 10), Expanded(child: Text(appName(), maxLines: 1, overflow: TextOverflow.ellipsis, style: disp(15, color: p.ink)))]),
        actions: [TextButton(onPressed: () => app.setLang(ar ? 'en' : 'ar'), child: Text(ar ? 'English' : 'العربية', style: txt(15, bold: true, color: p.ink))), const SizedBox(width: 6)],
      ),
      body: Loader(
        route: 'home',
        skeleton: const Column(children: [Skeleton(count: 1, height: 250), Skeleton(count: 3)]),
        live: (d) => asList(asMap(d)['live']).isNotEmpty,
        builder: _body,
      ),
    );
  }

  List<Widget> _body(BuildContext context, Object? data) {
    final p = Pal.of(context), d = asMap(data);
    final live = asList(d['live']), up = upcomingOnly(asList(d['upcoming'])), res = asList(d['results']), news = asList(d['news']);
    final top = live.firstOrNull ?? up.firstOrNull ?? res.firstOrNull;
    final list = (tab == 'results' ? res : up.where((m) => !identical(m, top))).take(8).toList();
    final banners = asList(d['banners']).where((b) => isUrl(b['image'])).toList(), poll = asMap(d['poll']);
    return [
      if (top != null) MatchHero(top, label: isLive(top) ? t('live_now') : (up.isNotEmpty ? t('next_match') : t('results'))),
      const OfflineBar(),
      SizedBox(
        height: 134,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(gutter(context), 14, gutter(context), 4),
          itemCount: app.competitions.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final c = app.competitions[i];
            return SizedBox(
              width: 96,
              child: Panel(
                onTap: () => go(context, CompetitionPage(c)),
                padding: const EdgeInsets.fromLTRB(6, 12, 6, 4),
                child: Column(children: [
                  CompLogo(c, 48),
                  const SizedBox(height: 7),
                  Expanded(child: Center(child: Text(nameOf(c), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: txt(12, bold: true, color: p.ink, height: 1.35)))),
                ]),
              ),
            );
          },
        ),
      ),
      Gut(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (live.length > 1) ...[Head(t('live_now')), Panel(child: Lined([for (final m in live.skip(1)) MatchRow(m)]))],
          Head(t('matches'), onAll: () => go(context, CompetitionPage(null, type: tab))),
          Seg([('upcoming', t('upcoming')), ('results', t('results'))], tab, (k) => setState(() => tab = k), color: p.line),
          if (list.isEmpty) Message(Icons.calendar_today_outlined, t(tab == 'results' ? 'no_results' : 'no_upcoming')) else ...fixtures(context, list),
        ]),
      ),
      if (banners.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: gutter(context)),
              itemCount: banners.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => Semantics(
                label: str(banners[i]['title']),
                child: SizedBox(width: 320, child: Panel(onTap: isUrl(banners[i]['link']) ? () => openUrl(banners[i]['link']) : null, child: NewsImage(banners[i], w: 1200))),
              ),
            ),
          ),
        ),
      Gut(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (poll.isNotEmpty) ...[Head(t('polls'), onAll: () => go(context, const PollsPage())), PollCard(poll)],
          Head(t('latest_news'), onAll: () => widget.openTab(3)),
          if (news.isEmpty) Message(Icons.newspaper, t('no_news')) else ...[NewsLead(news.first), Lined([for (final n in news.skip(1).take(5)) NewsRow(n)])],
        ]),
      ),
    ];
  }
}

/* ================= matches ================= */
class MatchesPage extends StatelessWidget {
  const MatchesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget card(Json? c, Widget picture, String title, String sub, Color color) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Panel(
            onTap: () => go(context, CompetitionPage(c)),
            child: Container(
              constraints: const BoxConstraints(minHeight: 92),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(border: BorderDirectional(start: BorderSide(color: color, width: 4))),
              child: Row(children: [
                picture,
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: txt(15, bold: true, color: p.ink)), if (sub.isNotEmpty) Text(sub, style: txt(13, color: p.muted))])),
              ]),
            ),
          ),
        );
    return Scaffold(
      appBar: topBar(context, t('matches')),
      body: Loader(
        route: 'matches',
        params: const {'type': 'live', 'per_page': '20'},
        live: (d) => asList(asMap(d)['items']).isNotEmpty,
        skeleton: const SizedBox.shrink(),
        optional: true,
        builder: (context, d) {
          final live = asList(asMap(d)['items']);
          return [if (live.isNotEmpty) Gut(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Head(t('live_now')), ...fixtures(context, live)]))];
        },
        foot: [
          Gut(
            top: 6,
            child: Column(children: [
              card(null, Container(width: 60, height: 60, decoration: BoxDecoration(color: p.sunk, borderRadius: BorderRadius.circular(6)), child: Icon(Icons.sports_soccer, size: 32, color: p.brand)), t('all_matches'), t('all_comps'), p.brand),
              for (final c in app.competitions) card(c, CompLogo(c, 60), nameOf(c), str(c['season']), compColor(c)),
            ]),
          ),
        ],
      ),
    );
  }
}

class CompetitionPage extends StatefulWidget {
  const CompetitionPage(this.comp, {super.key, this.type = 'upcoming'});

  /// null = all competitions
  final Json? comp;
  final String type;
  @override
  State<CompetitionPage> createState() => _CompetitionPageState();
}

class _CompetitionPageState extends State<CompetitionPage> {
  late String type = widget.type;

  @override
  Widget build(BuildContext context) {
    final c = widget.comp, id = str(c?['id']);
    final kinds = ['upcoming', 'results', if (yes(c?['show_standings'])) ...['table', 'scorers']];
    final head = <Widget>[
      if (c != null) TitleHero(color: compColor(c), picture: CompLogo(c, 76), title: nameOf(c), sub: str(c['season'])),
      _surface(context, Tabs(kinds, type, (k) => setState(() => type = k))),
    ];
    return Scaffold(
      appBar: topBar(context, c == null ? t('all_matches') : t('matches')),
      body: switch (type) {
        'table' => TableView(id, head: head),
        'scorers' => ScorersView(id, head: head),
        _ => Paged(
            key: ValueKey(type),
            route: 'matches',
            params: {'type': type, 'competition': id, 'per_page': '30'},
            keep: type == 'upcoming' ? isUpcoming : null,
            head: head,
            empty: Message(Icons.calendar_today_outlined, t(type == 'upcoming' ? 'no_upcoming' : 'no_results')),
            builder: (context, list) => [for (final w in fixtures(context, list, byComp: c == null)) Gut(child: w)],
          ),
      },
    );
  }
}

/* ================= one match ================= */
class MatchPage extends StatefulWidget {
  const MatchPage(this.id, {super.key, this.title = ''});
  final int id;
  final String title;
  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> {
  String tab = 'events';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: topBar(context, widget.title),
        body: Loader(
          route: 'match/${widget.id}',
          skeleton: const Column(children: [Skeleton(count: 1, height: 260), Skeleton(count: 3)]),
          live: (d) => isLive(asMap(asMap(d)['match'])),
          builder: (context, data) {
            final d = asMap(data), m = asMap(d['match']);
            return [
              MatchHero(m, below: _scorers(d, m)),
              _surface(context, Tabs(const ['events', 'lineups', 'info'], tab, (k) => setState(() => tab = k))),
              const OfflineBar(),
              Gut(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: switch (tab) { 'events' => _events(context, d, m), 'lineups' => _lineups(context, d, m), _ => _info(context, d, m) })),
            ];
          },
        ),
      );

  Widget? _scorers(Json d, Json m) {
    final g = asList(d['events']).where((e) => _goals.contains(e['type'])).toList();
    if (g.isEmpty || !hasScore(m)) return null;
    Widget side(bool away) => Expanded(
          child: Column(crossAxisAlignment: away ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
            // the marks keep the minute after the name in both directions
            for (final e in g.where((e) => (e['side'] == 'away') == away)) Text('\u2068${str(e['player'])}\u2069 \u2066${eventMinute(e)}\u2069', textAlign: away ? TextAlign.start : TextAlign.end, style: txt(14, color: Colors.white, height: 1.6)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.only(top: 14),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colors.white30))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [side(false), const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Icon(Icons.sports_soccer, size: 20, color: Colors.white)), side(true)]),
    );
  }

  List<Widget> _events(BuildContext context, Json d, Json m) {
    final events = asList(d['events']).reversed.toList(), poll = asMap(d['poll']);
    return [
      if (isLive(m)) ?_link(m['live_url'], Icons.live_tv, t('watch_live')),
      if (events.isEmpty) Message(Icons.schedule, t('no_events')) else Padding(padding: const EdgeInsets.only(top: 16), child: Panel(padding: const EdgeInsets.symmetric(vertical: 6), child: Column(children: [for (final e in events) EventRow(e)]))),
      if (poll.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 16), child: PollCard(poll)),
    ];
  }

  List<Widget> _lineups(BuildContext context, Json d, Json m) {
    final p = Pal.of(context), all = asList(d['lineups']);
    if (all.isEmpty) return [Message(Icons.people_outline, t('no_lineups'))];
    Widget row(Json x) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 26, child: Text(str(x['number']).isEmpty ? '-' : str(x['number']), textAlign: TextAlign.center, style: disp(14, w: FontWeight.w600, color: yes(x['starter']) ? p.brand : p.muted))),
            const SizedBox(width: 6),
            Expanded(child: Text.rich(TextSpan(text: str(x['name']), children: [if (yes(x['captain'])) TextSpan(text: ' (C)', style: TextStyle(color: p.bronze, fontWeight: FontWeight.w600))]), style: txt(14, color: p.ink))),
          ]),
        );
    Widget col(String side) {
      final list = all.where((x) => (x['side'] == 'away') == (side == 'away')).toList(), team = asMap(m[side]);
      final bench = list.where((x) => !yes(x['starter'])).toList();
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [TeamLogo(team, 28), const SizedBox(width: 8), Expanded(child: Text(nameOf(team), style: disp(14, w: FontWeight.w600, color: p.ink)))]),
            Divider(height: 22, color: p.line),
            for (final x in list) if (yes(x['starter'])) row(x),
            if (bench.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14, bottom: 4), child: Text(t('subs'), style: disp(14, w: FontWeight.w600, color: p.muted))),
            for (final x in bench) row(x),
          ]),
        ),
      );
    }

    return [
      Padding(padding: const EdgeInsets.only(top: 16), child: Panel(child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [col('home'), VerticalDivider(width: 1, color: p.line), col('away')])))),
    ];
  }

  List<Widget> _info(BuildContext context, Json d, Json m) {
    final p = Pal.of(context), k = dt(m['kickoff']), open = m['status'] != 'finished', h2h = asList(d['h2h']);
    final rows = [
      (Icons.emoji_events_outlined, 'competition', nameOf(asMap(m['competition']))), (Icons.calendar_today_outlined, 'date', fmtDay(k, relative: false)), (Icons.schedule, 'time', fmtTime(k)),
      (Icons.location_on_outlined, 'venue', str(m['venue'])), (Icons.sports, 'referee', str(m['referee'])), (Icons.tv, 'tv', str(m['tv_channel'])), (Icons.people_outline, 'attendance', str(m['attendance'])),
    ].where((r) => r.$3.isNotEmpty);
    return [
      if (open) ?_link(m['live_url'], Icons.live_tv, t('watch_live')),
      ?_link(m['highlights_url'], Icons.play_circle_outline, t('highlights')),
      if (open) ?_link(m['ticket_url'], Icons.confirmation_number_outlined, t('tickets'), color: Pal.green),
      const SizedBox(height: 16),
      Panel(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Lined([
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(children: [
                Icon(r.$1, size: 20, color: p.muted),
                const SizedBox(width: 12),
                Text(t(r.$2), style: txt(14, color: p.muted)),
                const SizedBox(width: 12),
                Expanded(child: Text(r.$3, textAlign: TextAlign.end, style: txt(14, bold: true, color: p.ink))),
              ]),
            ),
        ]),
      ),
      if (h2h.isNotEmpty) ...[Head(t('h2h')), ...fixtures(context, h2h)],
    ];
  }
}

class EventRow extends StatelessWidget {
  const EventRow(this.e, {super.key});
  final Json e;

  Widget _icon(Pal p) {
    Widget card(Color a, [Color? b]) => Container(width: 14, height: 20, decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, stops: const [.5, .5], colors: [a, b ?? a])));
    const yellow = Color(0xFFF5C518);
    return switch (e['type']) {
      'yellow' => card(yellow),
      'red' => card(Pal.live),
      'second_yellow' => card(yellow, Pal.live),
      'sub' => Icon(Icons.swap_vert, size: 22, color: p.pitch),
      'missed_penalty' => Icon(Icons.highlight_off, size: 20, color: p.muted),
      'own_goal' => Icon(Icons.sports_soccer, size: 20, color: p.brand),
      'var' => Icon(Icons.tv, size: 20, color: p.ink),
      _ => Icon(Icons.sports_soccer, size: 20, color: p.ink),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), away = e['side'] == 'away', type = str(e['type']), align = away ? TextAlign.start : TextAlign.end;
    final player = str(e['player']), other = str(e['player2']);
    final icon = SizedBox(width: 24, height: 24, child: Center(child: _icon(p)));
    final text = Expanded(
      child: Column(crossAxisAlignment: away ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
        Text(player.isEmpty ? t(type) : player, textAlign: align, style: txt(14, bold: true, color: p.ink)),
        if (other.isNotEmpty) Text('${type == 'sub' ? '↓ ' : ''}$other', textAlign: align, style: txt(12, color: p.muted)),
        if (player.isNotEmpty && type != 'sub') Text(t(type), textAlign: align, style: txt(12, color: p.muted)),
      ]),
    );
    final cell = Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: away ? [icon, const SizedBox(width: 8), text] : [text, const SizedBox(width: 8), icon]));
    return Container(
      color: _goals.contains(type) ? p.sunk : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        away ? const Spacer() : cell,
        SizedBox(width: 62, child: Text(eventMinute(e), textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: disp(14, w: FontWeight.w600, color: p.ink, height: 1.6))),
        away ? cell : const Spacer(),
      ]),
    );
  }
}

/* ================= standings ================= */
class StandingsPage extends StatefulWidget {
  const StandingsPage({super.key});
  @override
  State<StandingsPage> createState() => _StandingsPageState();
}

class _StandingsPageState extends State<StandingsPage> {
  String? id;
  String tab = 'table';

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), list = app.competitions.where((c) => yes(c['show_standings'])).toList();
    final sel = list.any((c) => str(c['id']) == id) ? id! : (list.isEmpty ? '' : str(list.first['id']));
    final head = <Widget>[
      SizedBox(
        height: 62,
        child: ListView.separated(
          key: const PageStorageKey('comps'),
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(gutter(context), 14, gutter(context), 0),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final on = str(list[i]['id']) == sel;
            return Semantics(
              selected: on,
              button: true,
              child: Material(
                color: p.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: on ? p.ink : p.line, width: on ? 2 : 1)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => id = str(list[i]['id'])),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(children: [CompLogo(list[i], 26), const SizedBox(width: 8), Text(nameOf(list[i]), style: txt(14, bold: true, color: on ? p.ink : p.muted))])),
                ),
              ),
            );
          },
        ),
      ),
      Gut(top: 4, child: Tabs(const ['table', 'scorers'], tab, (k) => setState(() => tab = k))),
    ];
    return Scaffold(
      appBar: topBar(context, t('standings')),
      body: sel.isEmpty ? Message(Icons.format_list_numbered, t('no_table')) : (tab == 'table' ? TableView(sel, head: head) : ScorersView(sel, head: head)),
    );
  }
}

class TableView extends StatelessWidget {
  const TableView(this.id, {super.key, required this.head});
  final String id;
  final List<Widget> head;

  @override
  Widget build(BuildContext context) => Loader(
        key: ValueKey('table$id'),
        route: 'standings/$id',
        head: head,
        skeleton: const Skeleton(count: 8, height: 46),
        builder: (context, d) {
          final groups = asList(asMap(d)['groups']).where((g) => asList(g['rows']).isNotEmpty).toList();
          return [const OfflineBar(), if (groups.isEmpty) Message(Icons.format_list_numbered, t('no_table')), for (final g in groups) Gut(top: 16, child: Panel(padding: const EdgeInsets.symmetric(horizontal: 6), child: _group(context, g)))];
        },
      );

  Widget _group(BuildContext context, Json g) {
    final p = Pal.of(context);
    Widget cell(String s, double w, TextStyle style) => SizedBox(width: w, child: Text(s, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: style));
    final small = txt(12, bold: true, color: p.muted), n = txt(14, color: p.ink);
    return Lined([
      if (str(g['group']).isNotEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(str(g['group']), style: disp(16, color: p.ink))),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [cell('#', 32, small), Expanded(child: Text(t('team'), style: small)), for (final k in ['p', 'w', 'd', 'l', 'gd']) cell(t(k), 30, small), cell(t('pts'), 42, small)]),
      ),
      for (final r in asList(g['rows']))
        InkWell(
          onTap: () => go(context, TeamPage(num0(asMap(r['team'])['id']))),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(children: [
              cell('${num0(r['position'])}', 32, disp(14, w: FontWeight.w600, color: num0(r['position']) == 1 ? p.pitch : (num0(r['position']) <= 3 ? p.bronze : p.muted))),
              TeamLogo(asMap(r['team']), 28),
              const SizedBox(width: 9),
              Expanded(child: Text(nameOf(asMap(r['team'])), style: txt(14, bold: true, color: p.ink, height: 1.35))),
              for (final k in ['played', 'won', 'drawn', 'lost']) cell('${num0(r[k])}', 30, n),
              cell('${num0(r['gd']) > 0 ? '+' : ''}${num0(r['gd'])}', 30, n),
              cell('${num0(r['points'])}', 42, disp(16, color: p.ink)),
            ]),
          ),
        ),
    ]);
  }
}

class ScorersView extends StatelessWidget {
  const ScorersView(this.id, {super.key, required this.head});
  final String id;
  final List<Widget> head;

  @override
  Widget build(BuildContext context) => Loader(
        key: ValueKey('scorers$id'),
        route: 'scorers/$id',
        head: head,
        skeleton: const Skeleton(count: 6, height: 66),
        builder: (context, d) {
          final p = Pal.of(context), list = asList(d);
          if (list.isEmpty) return [const OfflineBar(), Message(Icons.sports_soccer, t('no_scorers'))];
          return [
            const OfflineBar(),
            Gut(top: 14, bottom: 8, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final k in ['scorers', 'goals']) Text(t(k), style: txt(12, bold: true, color: p.muted))]))),
            Gut(
              child: Panel(
                child: Lined([
                  for (final (i, s) in list.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(children: [
                        SizedBox(width: 26, child: Text('${i + 1}', textAlign: TextAlign.center, style: disp(14, w: FontWeight.w600, color: i == 0 ? p.pitch : p.muted))),
                        const SizedBox(width: 10),
                        Photo(s['photo']),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(!ar && str(s['player_en']).isNotEmpty ? str(s['player_en']) : str(s['player']), style: txt(14, bold: true, color: p.ink)),
                            const SizedBox(height: 3),
                            Row(children: [TeamLogo(asMap(s['team']), 18), const SizedBox(width: 6), Flexible(child: Text(nameOf(asMap(s['team'])), style: txt(12, color: p.muted)))]),
                          ]),
                        ),
                        SizedBox(width: 38, child: Text('${num0(s['goals'])}', textAlign: TextAlign.center, style: disp(20, color: p.ink))),
                      ]),
                    ),
                ]),
              ),
            ),
          ];
        },
      );
}

/* ================= news ================= */
class NewsPage extends StatelessWidget {
  const NewsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: topBar(context, t('news')),
        body: Paged(
          route: 'news',
          params: const {'per_page': '20'},
          empty: Message(Icons.newspaper, t('no_news')),
          builder: (context, list) => [
            Gut(top: 16, child: NewsLead(list.first)),
            for (final (i, n) in list.skip(1).indexed) Gut(child: Column(children: [if (i > 0) Divider(height: 1, color: Pal.of(context).line), NewsRow(n)])),
          ],
        ),
      );
}

class ArticlePage extends StatelessWidget {
  const ArticlePage(this.id, {super.key});
  final int id;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: topBar(context, t('news')),
        body: Loader(
          route: 'news/$id',
          skeleton: const Column(children: [Skeleton(count: 1, height: 240), Skeleton(count: 3, height: 40)]),
          builder: (context, d) {
            final p = Pal.of(context), n = asMap(d), video = _link(n['video_url'], Icons.play_circle_outline, t('watch_video'));
            return [
              if (isUrl(n['image'])) AspectRatio(aspectRatio: 1.6, child: NewsImage(n, w: 1200)),
              const OfflineBar(),
              Gut(
                top: 20,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(titleOf(n), style: disp(22, color: p.ink, height: 1.6)),
                  const SizedBox(height: 8),
                  Text(fmtShort(dt(n['published_at'])), style: txt(14, color: p.muted)),
                  ?video,
                  const SizedBox(height: 18),
                  SelectableText(bodyOf(n), style: txt(16, color: p.ink, height: 1.95)),
                ]),
              ),
            ];
          },
        ),
      );
}

/* ================= more ================= */
class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget item(IconData icon, String key, VoidCallback onTap) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(children: [Icon(icon, size: 22, color: p.brand), const SizedBox(width: 14), Expanded(child: Text(t(key), style: txt(16, bold: true, color: p.ink))), Icon(Icons.chevron_right, size: 20, color: p.muted)]),
          ),
        );
    final social = [for (final s in const [('instagram', 'Instagram'), ('x', 'X'), ('youtube', 'YouTube'), ('facebook', 'Facebook'), ('tiktok', 'TikTok'), ('snapchat', 'Snapchat')]) if (isUrl(setting(s.$1))) s];
    return Scaffold(
      appBar: topBar(context, t('more')),
      body: ListView(padding: EdgeInsets.symmetric(horizontal: gutter(context)), children: [
        Padding(padding: const EdgeInsets.symmetric(vertical: 22), child: Row(children: [const Crest(height: 68), const SizedBox(width: 14), Expanded(child: Text(appName(), style: disp(18, color: p.ink)))])),
        Panel(
          child: Lined([
            item(Icons.shield_outlined, 'teams', () => go(context, const TeamsPage())),
            item(Icons.how_to_vote_outlined, 'polls', () => go(context, const PollsPage())),
            item(Icons.info_outline, 'about', () => go(context, const AboutPage())),
            for (final (icon, key, url) in const [(Icons.confirmation_number_outlined, 'tickets', 'tickets_url'), (Icons.language, 'website', 'website_url'), (Icons.lock_outline, 'privacy', 'privacy_url')])
              if (isUrl(setting(url))) item(icon, key, () => openUrl(setting(url))),
          ]),
        ),
        const SizedBox(height: 16),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t('language'), style: disp(14, w: FontWeight.w600, color: p.ink)),
            const SizedBox(height: 10),
            Seg(const [('ar', 'العربية'), ('en', 'English')], app.lang, app.setLang),
            const SizedBox(height: 20),
            Text(t('theme'), style: disp(14, w: FontWeight.w600, color: p.ink)),
            const SizedBox(height: 10),
            Seg([for (final m in ThemeMode.values) (m.name, t('theme_${m.name}'))], app.theme.name, (k) => app.setTheme(ThemeMode.values.byName(k))),
          ]),
        ),
        if (social.isNotEmpty) ...[
          Head(t('follow_us')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in social) OutlinedButton(onPressed: () => openUrl(setting(s.$1)), style: OutlinedButton.styleFrom(backgroundColor: p.surface, side: BorderSide(color: p.line), minimumSize: const Size(60, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), child: Text(s.$2, style: txt(14, bold: true, color: p.ink))),
          ]),
        ],
        Padding(padding: const EdgeInsets.symmetric(vertical: 30), child: Text('${t('version')} ${Config.version}', textAlign: TextAlign.center, style: txt(14, color: p.muted))),
      ]),
    );
  }
}

class TeamsPage extends StatelessWidget {
  const TeamsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: topBar(context, t('teams')),
        body: Loader(
          route: 'teams',
          skeleton: const Skeleton(count: 5, height: 110),
          builder: (context, d) {
            final p = Pal.of(context), list = asList(d);
            return [
              const OfflineBar(),
              if (list.isEmpty) Message(Icons.shield_outlined, t('no_teams')),
              Gut(
                top: 16,
                child: GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 140, mainAxisExtent: 142, mainAxisSpacing: 10, crossAxisSpacing: 10),
                  children: [
                    for (final o in list)
                      Panel(
                        onTap: () => go(context, TeamPage(num0(o['id']))),
                        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                        child: Column(children: [TeamLogo(o, 60), const SizedBox(height: 8), Expanded(child: Center(child: Text(nameOf(o), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: txt(14, bold: true, color: p.ink, height: 1.35))))]),
                      ),
                  ],
                ),
              ),
            ];
          },
        ),
      );
}

class TeamPage extends StatefulWidget {
  const TeamPage(this.id, {super.key});
  final int id;
  @override
  State<TeamPage> createState() => _TeamPageState();
}

class _TeamPageState extends State<TeamPage> {
  String tab = 'upcoming';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: topBar(context, ''),
        body: Loader(
          route: 'team/${widget.id}',
          skeleton: const Column(children: [Skeleton(count: 1, height: 120), Skeleton()]),
          builder: (context, data) {
            final d = asMap(data), tm = asMap(d['team']);
            final sub = [str(tm['stadium']), str(tm['city']), if (yes(tm['founded'])) '${t('founded')} ${tm['founded']}'].where((s) => s.isNotEmpty).join(ar ? '، ' : ', ');
            final list = tab == 'results' ? asList(d['results']) : upcomingOnly(asList(d['upcoming']));
            return [
              TitleHero(color: Pal.red, picture: Disc(tm, 88), title: nameOf(tm), sub: sub),
              _surface(context, Tabs(const ['upcoming', 'results', 'squad'], tab, (k) => setState(() => tab = k))),
              const OfflineBar(),
              Gut(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (tab == 'squad') ..._squad(context, asList(d['players'])) else if (list.isEmpty) Message(Icons.calendar_today_outlined, t(tab == 'results' ? 'no_results' : 'no_upcoming')) else ...fixtures(context, list),
                ]),
              ),
            ];
          },
        ),
      );

  List<Widget> _squad(BuildContext context, List<Json> players) {
    final p = Pal.of(context), groups = <String, List<Json>>{};
    const order = ['GK', 'DF', 'MF', 'FW', 'CO', 'other'];
    for (final x in players) {
      (groups[order.contains(x['position']) ? str(x['position']) : 'other'] ??= []).add(x);
    }
    if (groups.isEmpty) return [Message(Icons.people_outline, t('no_squad'))];
    return [
      for (final k in order)
        if (groups[k] != null) ...[
          Head(t(k)),
          Panel(
            child: Lined([
              for (final x in groups[k]!)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(children: [
                    Photo(x['photo']),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(nameOf(x), style: txt(14, bold: true, color: p.ink)), if (str(x['nationality']).isNotEmpty) Text(str(x['nationality']), style: txt(12, color: p.muted))])),
                    if (yes(x['number'])) SizedBox(width: 38, child: Text('${num0(x['number'])}', textAlign: TextAlign.center, style: disp(18, color: p.ink))),
                  ]),
                ),
            ]),
          ),
        ],
    ];
  }
}

class PollsPage extends StatelessWidget {
  const PollsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: topBar(context, t('polls')),
        body: Loader(
          route: 'polls',
          skeleton: const Skeleton(count: 3, height: 200),
          builder: (_, d) => [const OfflineBar(), if (asList(d).isEmpty) Message(Icons.how_to_vote_outlined, t('no_polls')), for (final x in asList(d)) Gut(top: 14, child: PollCard(x, key: ValueKey(x['id'])))],
        ),
      );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), a = setting('about_ar'), e = setting('about_en');
    return Scaffold(
      appBar: topBar(context, t('about')),
      body: ListView(padding: EdgeInsets.fromLTRB(gutter(context), 28, gutter(context), 28), children: [
        const Center(child: Crest(height: 140)),
        const SizedBox(height: 20),
        Text(appName(), textAlign: TextAlign.center, style: disp(21, color: p.ink)),
        const SizedBox(height: 18),
        SelectableText(ar ? (a.isEmpty ? e : a) : (e.isEmpty ? a : e), style: txt(16, color: p.ink, height: 1.95)),
      ]),
    );
  }
}
