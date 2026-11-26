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
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    // Save today's estimate snapshot whenever the real data changes.
    ref.listen(summaryProvider, (_, next) {
      if (!ref.read(settingsProvider).demoMode) {
        ref.read(recordsProvider.notifier).snapshot(next);
      }
    });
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
