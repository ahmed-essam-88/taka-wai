import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/l10n/strings.dart';
import 'core/services/providers.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/shell.dart';
import 'core/widgets/splash.dart';
import 'features/settings/domain/settings.dart';

class TakaWaiApp extends ConsumerStatefulWidget {
  final bool skipSplash;
  const TakaWaiApp({super.key, this.skipSplash = false});
  @override
  ConsumerState<TakaWaiApp> createState() => _TakaWaiAppState();
}

class _TakaWaiAppState extends ConsumerState<TakaWaiApp> {
  late bool _showSplash = !widget.skipSplash;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).sync(ref.read(settingsProvider));
    });
  }

  Future<void> _maybeTargetAlert() async {
    final s = ref.read(settingsProvider);
    final a = ref.read(analysisProvider);
    if (!s.notifTarget || s.demoMode || !a.overTarget) return;
    final box = ref.read(storeProvider).settings;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (box.get('lastTargetAlert') == today) return;
    await box.put('lastTargetAlert', today);
    await ref
        .read(notificationServiceProvider)
        .showTargetAlert(s, (a.targetUsedRatio ?? 1) * 100);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    // Save today's estimate snapshot whenever the real data changes.
    ref.listen(summaryProvider, (_, next) {
      if (!ref.read(settingsProvider).demoMode) {
        ref.read(recordsProvider.notifier).snapshot(next);
      }
    });
    ref.listen<AppSettings>(settingsProvider, (prev, next) {
      if (prev == null) return;
      if (prev.notifDaily != next.notifDaily ||
          prev.notifWeekly != next.notifWeekly ||
          prev.notifChallenge != next.notifChallenge ||
          prev.notifHour != next.notifHour ||
          prev.notifMinute != next.notifMinute ||
          prev.lang != next.lang) {
        ref.read(notificationServiceProvider).sync(next);
      }
      if (!prev.notifTarget && next.notifTarget) _maybeTargetAlert();
    });
    ref.listen(analysisProvider, (_, __) => _maybeTargetAlert());
    return MaterialApp(
      title: 'TAKA WAI',
      debugShowCheckedModeBanner: false,
      locale: Locale(s.lang),
      supportedLocales: L.supported,
      localizationsDelegates: const [
        L.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (s.theme) {
        ThemePref.light => ThemeMode.light,
        ThemePref.dark => ThemeMode.dark,
        ThemePref.system => ThemeMode.system,
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: _showSplash
            ? SplashPage(key: const ValueKey('splash'), onDone: () => setState(() => _showSplash = false))
            : const MainShell(key: ValueKey('shell')),
      ),
    );
  }
}
