import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:taka_wai/app.dart';
import 'package:taka_wai/core/l10n/strings.dart';
import 'package:taka_wai/core/services/providers.dart';
import 'package:taka_wai/core/services/store.dart';
import 'package:taka_wai/core/widgets/splash.dart';
import 'package:taka_wai/features/devices/domain/device.dart';
import 'package:taka_wai/features/energy_calculator/domain/energy_summary.dart';
import 'package:taka_wai/features/energy_calculator/domain/tariff.dart';
import 'package:taka_wai/features/reports/data/export_service.dart';
import 'package:taka_wai/features/reports/domain/report_builder.dart';
import 'package:taka_wai/features/settings/domain/settings.dart';

Future<Store> _store() async {
  final dir = await Directory.systemTemp.createTemp('taka_w');
  Hive.init(dir.path);
  final id = DateTime.now().microsecondsSinceEpoch;
  return Store(await Hive.openBox<String>('d$id'), await Hive.openBox<String>('s$id'),
      await Hive.openBox<String>('r$id'), await Hive.openBox<String>('p$id'));
}

Future<ProviderContainer> _pump(WidgetTester tester, {AppSettings? settings, bool splash = false}) async {
  final store = (await tester.runAsync(_store))!;
  if (settings != null) {
    await tester.runAsync(() => Store.writeMap(store.settings, 'app', settings.toJson()));
  }
  final container = ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
  await tester.binding.setSurfaceSize(const Size(420, 900));
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: TakaWaiApp(skipSplash: !splash)));
  await tester.pump(const Duration(milliseconds: 600));
  return container;
}

void main() {
  testWidgets('splash shows name + tagline then moves to the app', (tester) async {
    await _pump(tester, splash: true);
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.text('طاقة بوعي'), findsWidgets);
    expect(find.text('استهلاك أذكى. مستقبل أفضل.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Arabic is default and layout is RTL', (tester) async {
    await _pump(tester);
    expect(find.text('لوحة الطاقة'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.byType(NavigationBar)));
    expect(dir, TextDirection.rtl);
    expect(find.text('ابدأ بإضافة أول جهاز'), findsOneWidget);
  });

  testWidgets('English option switches to LTR', (tester) async {
    await _pump(tester, settings: const AppSettings(lang: 'en'));
    expect(find.text('Energy dashboard'), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(NavigationBar))), TextDirection.ltr);
  });

  testWidgets('navigation reaches every tab', (tester) async {
    await _pump(tester, settings: const AppSettings(lang: 'en'));
    for (final e in {'Devices': 'My devices', 'Insights': 'Smart recommendations', 'Reports': 'Reports', 'More': 'More'}.entries) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(e.key)));
      await tester.pumpAndSettle();
      expect(find.text(e.value), findsWidgets, reason: e.key);
    }
    await tester.tap(find.text('Energy Academy'));
    await tester.pumpAndSettle();
    expect(find.text('What is a kilowatt-hour?'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Challenges & rewards'));
    await tester.pumpAndSettle();
    expect(find.text('Switch off unneeded lights'), findsOneWidget);
  });

  testWidgets('add device: validation then live result then saved', (tester) async {
    final c = await _pump(tester, settings: const AppSettings(lang: 'en', flatTariff: 2, tariffConfigured: true));
    await tester.tap(find.text('Devices').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add device').first);
    await tester.pumpAndSettle();
    // invalid watts
    await tester.binding.setSurfaceSize(const Size(420, 2400));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '-5');
    await tester.pump();
    expect(find.text('Value cannot be negative'), findsOneWidget);
    expect(find.text('Fill all fields with valid values to see the result', skipOffstage: false), findsOneWidget);
    // valid values: 1000W, 1h, 30 days, qty 1 => 30 kWh, cost 60
    await tester.enterText(fields.at(0), 'Heater');
    await tester.enterText(fields.at(1), '1000');
    await tester.enterText(fields.at(2), '1');
    await tester.enterText(fields.at(3), '30');
    await tester.enterText(fields.at(4), '1');
    await tester.pump();
    expect(find.text('30 kWh', skipOffstage: false), findsWidgets);
    expect(find.text('60 EGP', skipOffstage: false), findsWidgets);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(c.read(realDevicesProvider).length, 1);
    expect(c.read(realDevicesProvider).first.name, 'Heater');
    expect(find.text('Heater'), findsOneWidget);
  });

  testWidgets('delete device asks for confirmation', (tester) async {
    final c = await _pump(tester, settings: const AppSettings(lang: 'en'));
    c.read(realDevicesProvider.notifier).state = [
      const Device(id: 'x', name: 'Lamp', category: DeviceCategory.lighting, watts: 10, dailyHours: 5, monthlyDays: 30, quantity: 1)
    ];
    await tester.pump();
    await tester.tap(find.text('Devices').last);
    await tester.pumpAndSettle();
    await tester.drag(find.text('Lamp'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete device?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Lamp'), findsOneWidget);
  });

  testWidgets('demo mode is clearly labelled', (tester) async {
    await _pump(tester, settings: const AppSettings(lang: 'en', demoMode: true, tariffConfigured: true));
    expect(find.text('Demo mode: sample data for display only'), findsOneWidget);
    expect(find.text('Monthly consumption'), findsWidgets);
  });

  testWidgets('quiz scores automatically', (tester) async {
    await _pump(tester, settings: const AppSettings(lang: 'en'));
    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Energy Academy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('What is a kilowatt-hour?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start quiz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 kWh'));
    await tester.pump();
    expect(find.text('Correct'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltage'));
    await tester.pump();
    expect(find.text('Wrong'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('On the device label'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('Your score: 2 of 3'), findsOneWidget);
  });

  test('PDF export builds a valid PDF (Arabic and English)', () async {
    final s = EnergySummary.compute(
        [const Device(id: '1', name: 'تكييف', category: DeviceCategory.airConditioner, watts: 1500, dailyHours: 8, monthlyDays: 30, quantity: 1)],
        const TariffPlan(flat: 2));
    final font = pw.Font.ttf(File('assets/fonts/Amiri-Regular.ttf').readAsBytesSync().buffer.asByteData());
    for (final loc in ['ar', 'en']) {
      final bytes = await ExportService.buildPdf(ReportBuilder.build(s, ReportPeriod.monthly), L(Locale(loc)), 'EGP', font);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1500));
      if (loc == 'ar') File('/tmp/taka-report-ar.pdf').writeAsBytesSync(bytes);
    }
  });
}
