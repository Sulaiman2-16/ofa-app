// Start-up, theme and the five tabs.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api.dart';
import 'core.dart';
import 'screens.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.init();
  await Api.init();
  runApp(const OfaApp());
}

ThemeData _theme(Brightness b) {
  final p = b == Brightness.dark ? Pal.dark : Pal.light;
  return ThemeData(
    brightness: b,
    fontFamily: 'Plex',
    scaffoldBackgroundColor: p.page,
    colorScheme: ColorScheme.fromSeed(seedColor: Pal.red, brightness: b, primary: p.brand, surface: p.surface, onSurface: p.ink),
    dividerColor: p.line,
  );
}

class OfaApp extends StatelessWidget {
  const OfaApp({super.key});
  @override
  Widget build(BuildContext context) => AppScope(
        notifier: app,
        child: ListenableBuilder(
          listenable: app,
          builder: (_, _) => MaterialApp(
            title: 'OFA',
            debugShowCheckedModeBanner: false,
            theme: _theme(Brightness.light),
            darkTheme: _theme(Brightness.dark),
            themeMode: app.theme,
            locale: Locale(app.lang),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (c, child) => MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: Theme.of(c).brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
                child: child!,
              ),
            ),
            home: const Boot(),
          ),
        ),
      );
}

/// Opens at once with saved data and updates itself a moment later.
class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  bool ready = false, failed = false;

  @override
  void initState() {
    super.initState();
    final saved = Api.peek('bootstrap');
    if (saved != null) {
      app.settings = asMap(asMap(saved)['settings']);
      app.competitions = asList(asMap(saved)['competitions']);
      ready = true;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Api.get('bootstrap');
      app.bootstrap(d);
      if (!mounted) return;
      setState(() => ready = true);
      Timer(const Duration(seconds: 4), warmLogos);
    } catch (_) {
      if (mounted) setState(() => failed = !ready);
    }
  }

  void _retry() {
    setState(() => failed = false);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), closed = ready && setting('maintenance') == '1';
    if (ready && !closed) return const Shell();
    return Scaffold(
      backgroundColor: p.surface,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Crest(height: 130),
            const SizedBox(height: 24),
            Text(appName(), textAlign: TextAlign.center, style: disp(18, color: p.ink)),
            const SizedBox(height: 24),
            if (closed) ...[
              Text(t('maintenance'), style: txt(15, bold: true, color: p.ink)),
              const SizedBox(height: 6),
              Text(setting('maintenance_msg'), textAlign: TextAlign.center, style: txt(14, color: p.muted)),
            ] else if (failed)
              Text(t('error'), textAlign: TextAlign.center, style: txt(14, color: p.muted))
            else
              SizedBox(width: 112, child: LinearProgressIndicator(minHeight: 4, color: p.brand, backgroundColor: p.line, borderRadius: BorderRadius.circular(4))),
            if (closed || failed) ...[const SizedBox(height: 20), Btn(t('retry'), onTap: _retry)],
          ]),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  static const _tabs = [
    ('home', Icons.home_outlined),
    ('matches', Icons.sports_soccer),
    ('standings', Icons.format_list_numbered),
    ('news', Icons.newspaper),
    ('more', Icons.menu),
  ];
  final _navs = List.generate(5, (_) => GlobalKey<NavigatorState>());
  final _opened = {0};
  int _tab = 0;

  Widget _root(int i) => switch (i) { 0 => HomePage(openTab: _open), 1 => const MatchesPage(), 2 => const StandingsPage(), 3 => const NewsPage(), _ => const MorePage() };

  void _open(int i) {
    if (i == _tab) {
      _navs[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() {
        _tab = i;
        _opened.add(i);
      });
    }
  }

  void _back() {
    final nav = _navs[_tab].currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
    } else if (_tab != 0) {
      setState(() => _tab = 0);
    } else {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _back();
      },
      child: Scaffold(
        body: IndexedStack(index: _tab, children: [
          for (var i = 0; i < 5; i++)
            _opened.contains(i) ? Navigator(key: _navs[i], onGenerateRoute: (s) => MaterialPageRoute(settings: s, builder: (_) => _root(i))) : const SizedBox.shrink(),
        ]),
        bottomNavigationBar: Material(
          color: p.surface,
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 64,
                child: Row(children: [
                  for (final (i, x) in _tabs.indexed)
                    Expanded(
                      child: Semantics(
                        selected: i == _tab,
                        button: true,
                        child: InkWell(
                          onTap: () => _open(i),
                          child: Stack(alignment: Alignment.topCenter, children: [
                            if (i == _tab) Container(width: 36, height: 3, decoration: BoxDecoration(color: p.brand, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)))),
                            Center(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Icon(x.$2, size: 24, color: i == _tab ? p.brand : p.muted),
                                const SizedBox(height: 3),
                                Text(t(x.$1), maxLines: 1, style: txt(12, bold: true, color: i == _tab ? p.brand : p.muted, height: 1.3)),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
