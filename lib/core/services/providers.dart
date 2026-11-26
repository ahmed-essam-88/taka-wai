import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/devices/data/demo_data.dart';
import '../../features/devices/domain/device.dart';
import '../../features/energy_calculator/domain/energy_summary.dart';
import '../../features/reports/domain/energy_record.dart';
import '../../features/settings/domain/settings.dart';
import '../../features/smart_analysis/domain/analysis_engine.dart';
import '../../features/notifications/notification_service.dart';
import 'store.dart';

/// Overridden in main() (and in tests) with an opened [Store].
final storeProvider = Provider<Store>((ref) => throw UnimplementedError());

/// No-op by default (tests, desktop); main() overrides with the real one.
final notificationServiceProvider =
    Provider<NotificationService>((ref) => const NoopNotificationService());

// ---------- Settings ----------
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final j = Store.readMap(ref.read(storeProvider).settings, 'app');
    return j == null ? const AppSettings() : AppSettings.fromJson(j);
  }

  Future<void> update(AppSettings s) async {
    state = s;
    await Store.writeMap(ref.read(storeProvider).settings, 'app', s.toJson());
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

// ---------- Devices ----------
class DevicesNotifier extends Notifier<List<Device>> {
  @override
  List<Device> build() {
    final box = ref.read(storeProvider).devices;
    final out = <Device>[];
    for (final key in box.keys) {
      final m = Store.readMap(box, key as String);
      if (m != null) {
        try {
          out.add(Device.fromJson(m));
        } catch (_) {}
      }
    }
    out.sort((a, b) => a.id.compareTo(b.id));
    return out;
  }

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> save(Device d) async {
    final i = state.indexWhere((x) => x.id == d.id);
    state = i < 0
        ? [...state, d]
        : [for (final x in state) x.id == d.id ? d : x];
    await Store.writeMap(ref.read(storeProvider).devices, d.id, d.toJson());
  }

  Future<void> remove(String id) async {
    state = state.where((d) => d.id != id).toList();
    await ref.read(storeProvider).devices.delete(id);
  }
}

final realDevicesProvider =
    NotifierProvider<DevicesNotifier, List<Device>>(DevicesNotifier.new);

/// The devices the app currently shows: demo sample or the user's own.
final devicesProvider = Provider<List<Device>>((ref) {
  final demo = ref.watch(settingsProvider.select((s) => s.demoMode));
  return demo ? demoDevices : ref.watch(realDevicesProvider);
});

final summaryProvider = Provider<EnergySummary>((ref) {
  final plan = ref.watch(settingsProvider.select((s) => s.plan));
  return EnergySummary.compute(ref.watch(devicesProvider), plan);
});

final analysisProvider = Provider<AnalysisResult>((ref) {
  final target = ref.watch(settingsProvider.select((s) => s.monthlyTargetKwh));
  return const RuleBasedAnalysisEngine()
      .analyze(ref.watch(summaryProvider), monthlyTargetKwh: target);
});

// ---------- Energy records (daily snapshots of the estimate) ----------
class RecordsNotifier extends Notifier<List<EnergyRecord>> {
  @override
  List<EnergyRecord> build() {
    final raw = ref.read(storeProvider).records.get('list');
    if (raw == null) return [];
    try {
      final l = (jsonDecode(raw) as List)
          .map((e) => EnergyRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      return l;
    } catch (_) {
      return [];
    }
  }

  /// Stores today's snapshot; replaces an earlier snapshot of the same day.
  Future<void> snapshot(EnergySummary s, {DateTime? now}) async {
    if (s.deviceCount == 0) return;
    final key = EnergyRecord.dateKey(now ?? DateTime.now());
    final rec = EnergyRecord(key, s.dailyKwh, s.monthlyKwh, s.monthlyCost);
    final next = [...state.where((r) => r.date != key), rec]
      ..sort((a, b) => a.date.compareTo(b.date));
    final trimmed = next.length > 730 ? next.sublist(next.length - 730) : next;
    state = trimmed;
    await ref
        .read(storeProvider)
        .records
        .put('list', jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }
}

final recordsProvider =
    NotifierProvider<RecordsNotifier, List<EnergyRecord>>(RecordsNotifier.new);
