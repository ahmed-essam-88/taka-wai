import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../energy_calculator/domain/tariff.dart';
import '../domain/settings.dart';
import '../../challenges/data/progress.dart';

const appVersion = '1.0.0';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _name, _flat, _cur, _target;
  late bool _tiered;
  late List<TextEditingController> _tierLimit, _tierPrice;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    String f(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
    _name = TextEditingController(text: s.profileName);
    _flat = TextEditingController(text: f(s.flatTariff));
    _cur = TextEditingController(text: s.currency);
    _target = TextEditingController(text: f(s.monthlyTargetKwh));
    _tiered = s.tiers.isNotEmpty;
    _tierLimit = [];
    _tierPrice = [];
    for (final t in s.tiers) {
      _tierLimit.add(TextEditingController(text: t.upToKwh == null ? '' : f(t.upToKwh!)));
      _tierPrice.add(TextEditingController(text: f(t.price)));
    }
    if (_tiered && _tierLimit.isEmpty) _addTier();
  }

  void _addTier() {
    setState(() {
      _tierLimit.add(TextEditingController());
      _tierPrice.add(TextEditingController());
    });
  }

  String? _v(String? Function(String?) f, String? v) {
    final k = f(v);
    return k == null ? null : L.of(context).t(k);
  }

  Future<void> _saveTariffAndTarget() async {
    final l = L.of(context);
    if (!(_form.currentState?.validate() ?? false)) return;
    final s = ref.read(settingsProvider);
    var tiers = <TariffTier>[];
    if (_tiered) {
      double prev = 0;
      for (var i = 0; i < _tierPrice.length; i++) {
        final isLast = i == _tierPrice.length - 1;
        final price = Validators.parseNumber(_tierPrice[i].text)!;
        double? limit;
        if (!isLast) {
          limit = Validators.parseNumber(_tierLimit[i].text)!;
          if (limit <= prev) {
            showSnack(context, l.t('set_tier_order'));
            return;
          }
          prev = limit;
        }
        tiers.add(TariffTier(limit, price));
      }
    }
    final cur = _cur.text.trim().isEmpty ? 'EGP' : _cur.text.trim();
    await ref.read(settingsProvider.notifier).update(s.copyWith(
          flatTariff: Validators.parseNumber(_flat.text) ?? s.flatTariff,
          tiers: tiers,
          tariffConfigured: true,
          currency: cur,
          monthlyTargetKwh: Validators.parseNumber(_target.text) ?? 0,
          profileName: _name.text.trim(),
        ));
    if (mounted) showSnack(context, l.t('set_saved'));
  }

  Widget _notifSwitch(String title, bool value, AppSettings Function(bool) next) {
    final l = L.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      value: value,
      onChanged: (v) async {
        final svc = ref.read(notificationServiceProvider);
        if (v) {
          final ok = await svc.requestPermission();
          if (!ok) {
            if (mounted) showSnack(context, l.t('set_notif_denied'));
            return;
          }
        }
        await ref.read(settingsProvider.notifier).update(next(v));
      },
    );
  }

  @override
  void dispose() {
    for (final c in [_name, _flat, _cur, _target, ..._tierLimit, ..._tierPrice]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    Widget h(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)));
    return Scaffold(
      appBar: AppBar(title: Text(l.t('set_title'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
          h(l.t('set_profile')),
          TextFormField(controller: _name, maxLength: 40, decoration: InputDecoration(labelText: l.t('set_name'), counterText: '')),
          h(l.t('set_language')),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: 'ar', label: Text('العربية')), ButtonSegment(value: 'en', label: Text('English'))],
            selected: {s.lang},
            onSelectionChanged: (v) => n.update(s.copyWith(lang: v.first)),
          ),
          h(l.t('set_theme')),
          SegmentedButton<ThemePref>(
            showSelectedIcon: false,
            segments: [for (final t in ThemePref.values) ButtonSegment(value: t, label: Text(l.t('theme_${t.name}')))],
            selected: {s.theme},
            onSelectionChanged: (v) => n.update(s.copyWith(theme: v.first)),
          ),
          h(l.t('set_tariff')),
          Text(l.t('set_tariff_note'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600)),
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [ButtonSegment(value: false, label: Text(l.t('set_tariff_flat'))), ButtonSegment(value: true, label: Text(l.t('set_tariff_tiered')))],
            selected: {_tiered},
            onSelectionChanged: (v) => setState(() {
              _tiered = v.first;
              if (_tiered && _tierLimit.isEmpty) _addTier();
            }),
          ),
          const SizedBox(height: 12),
          if (!_tiered)
            TextFormField(
              controller: _flat,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l.t('set_tariff_price')),
              validator: (v) => _v(Validators.tariff, v),
            )
          else ...[
            for (var i = 0; i < _tierPrice.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Expanded(
                    child: i == _tierPrice.length - 1
                        ? InputDecorator(decoration: InputDecoration(labelText: l.t('set_tier_last')), child: const Text('∞'))
                        : TextFormField(
                            controller: _tierLimit[i],
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(labelText: l.t('set_tier_up_to')),
                            validator: (v) => _v(Validators.watts, v)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                        controller: _tierPrice[i],
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: l.t('set_tier_price')),
                        validator: (v) => _v(Validators.tariff, v)),
                  ),
                  if (_tierPrice.length > 1)
                    IconButton(
                        onPressed: () => setState(() {
                              _tierLimit.removeAt(i).dispose();
                              _tierPrice.removeAt(i).dispose();
                            }),
                        icon: const Icon(Icons.remove_circle_outline_rounded, color: Brand.red)),
                ]),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(onPressed: _addTier, icon: const Icon(Icons.add_rounded), label: Text(l.t('set_tier_add'))),
            ),
          ],
          const SizedBox(height: 8),
          TextFormField(controller: _cur, maxLength: 6, decoration: InputDecoration(labelText: l.t('set_currency'), counterText: '')),
          h(l.t('set_target')),
          TextFormField(
            controller: _target,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l.t('set_target'), helperText: l.t('set_target_hint')),
            validator: (v) => _v(Validators.target, v),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(onPressed: _saveTariffAndTarget, icon: const Icon(Icons.check_rounded), label: Text(l.t('dev_save'))),
          h(l.t('set_demo')),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.t('set_demo')),
            subtitle: Text(l.t('set_demo_sub')),
            value: s.demoMode,
            onChanged: (v) => n.update(s.copyWith(demoMode: v)),
          ),
          h(l.t('set_notif')),
          Text(l.t('set_notif_note'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
          _notifSwitch(l.t('set_notif_daily'), s.notifDaily, (v) => s.copyWith(notifDaily: v)),
          if (s.notifDaily)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: Text(l.t('set_notif_time')),
              trailing: Text(TimeOfDay(hour: s.notifHour, minute: s.notifMinute).format(context)),
              onTap: () async {
                final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.notifHour, minute: s.notifMinute));
                if (t != null) n.update(s.copyWith(notifHour: t.hour, notifMinute: t.minute));
              },
            ),
          _notifSwitch(l.t('set_notif_weekly'), s.notifWeekly, (v) => s.copyWith(notifWeekly: v)),
          _notifSwitch(l.t('set_notif_target'), s.notifTarget, (v) => s.copyWith(notifTarget: v)),
          _notifSwitch(l.t('set_notif_challenge'), s.notifChallenge, (v) => s.copyWith(notifChallenge: v)),
          h(l.t('set_data')),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Brand.red),
            icon: const Icon(Icons.delete_forever_rounded),
            label: Text(l.t('set_clear_data')),
            onPressed: () async {
              final ok = await confirmDialog(context, title: l.t('set_clear_data'), body: l.t('set_clear_confirm'), confirmLabel: l.t('dev_delete'));
              if (!ok) return;
              await ref.read(storeProvider).clearData();
              ref.invalidate(realDevicesProvider);
              ref.invalidate(recordsProvider);
              ref.invalidate(progressProvider);
              if (context.mounted) showSnack(context, l.t('set_cleared'));
            },
          ),
          h(l.t('set_privacy')),
          Text(l.t('set_privacy_body'), style: const TextStyle(height: 1.6)),
          h(l.t('set_about')),
          Text(l.t('set_about_body'), style: const TextStyle(height: 1.6)),
          const SizedBox(height: 8),
          Text('Developer · المطوّر: احمد عصام محمد توفيق حسن', style: const TextStyle(height: 1.6)),
          const SizedBox(height: 8),
          Text('${l.t('set_version')}: $appVersion', style: const TextStyle(color: Colors.grey)),
        ]),
      ),
    );
  }
}
