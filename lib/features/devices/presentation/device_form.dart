import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../energy_calculator/domain/energy_summary.dart';
import '../domain/device.dart';
import 'devices_page.dart' show categoryIcon;

/// Add / edit form with a live calculation. With [quick] true nothing is saved.
class DeviceFormPage extends ConsumerStatefulWidget {
  final Device? device;
  final bool quick;
  const DeviceFormPage({super.key, this.device, this.quick = false});
  @override
  ConsumerState<DeviceFormPage> createState() => _DeviceFormPageState();
}

class _DeviceFormPageState extends ConsumerState<DeviceFormPage> {
  final _key = GlobalKey<FormState>();
  late DeviceCategory _cat;
  late final TextEditingController _name, _watts, _hours, _days, _qty, _tariff;

  @override
  void initState() {
    super.initState();
    final d = widget.device;
    _cat = d?.category ?? DeviceCategory.airConditioner;
    final def = categoryDefaults[_cat]!;
    String num0(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
    _name = TextEditingController(text: d?.name ?? '');
    _watts = TextEditingController(text: num0(d?.watts ?? def.watts));
    _hours = TextEditingController(text: num0(d?.dailyHours ?? def.hours));
    _days = TextEditingController(text: (d?.monthlyDays ?? def.days).toString());
    _qty = TextEditingController(text: (d?.quantity ?? 1).toString());
    _tariff = TextEditingController(text: d?.customTariff == null ? '' : num0(d!.customTariff!));
    for (final c in [_name, _watts, _hours, _days, _qty, _tariff]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _watts, _hours, _days, _qty, _tariff]) {
      c.dispose();
    }
    super.dispose();
  }

  void _pickCategory(DeviceCategory c) {
    final def = categoryDefaults[c]!;
    setState(() {
      _cat = c;
      if (widget.device == null) {
        _watts.text = def.watts.toStringAsFixed(0);
        _hours.text = def.hours == def.hours.roundToDouble() ? def.hours.toStringAsFixed(0) : '${def.hours}';
        _days.text = '${def.days}';
      }
    });
  }

  bool get _valid =>
      Validators.watts(_watts.text) == null &&
      Validators.hours(_hours.text) == null &&
      Validators.days(_days.text) == null &&
      Validators.quantity(_qty.text) == null &&
      Validators.optionalTariff(_tariff.text) == null;

  Device? _build() {
    if (!_valid) return null;
    final n = _name.text.trim();
    return Device(
      id: widget.device?.id ?? '',
      name: n.isEmpty ? L.of(context).t('cat_${_cat.name}') : n,
      category: _cat,
      watts: Validators.parseNumber(_watts.text)!,
      dailyHours: Validators.parseNumber(_hours.text)!,
      monthlyDays: Validators.parseNumber(_days.text)!.round(),
      quantity: Validators.parseNumber(_qty.text)!.round(),
      customTariff: Validators.parseNumber(_tariff.text),
    );
  }

  Future<void> _save() async {
    final l = L.of(context);
    if (!(_key.currentState?.validate() ?? false)) return;
    final built = _build();
    if (built == null) return;
    final notifier = ref.read(realDevicesProvider.notifier);
    final d = Device(
      id: widget.device?.id ?? notifier.newId(),
      name: built.name,
      category: built.category,
      watts: built.watts,
      dailyHours: built.dailyHours,
      monthlyDays: built.monthlyDays,
      quantity: built.quantity,
      customTariff: built.customTariff,
    );
    await notifier.save(d);
    if (!mounted) return;
    showSnack(context, l.t('dev_saved'));
    Navigator.of(context).pop();
  }

  String? _v(String? Function(String?) f, String? v) {
    final k = f(v);
    return k == null ? null : L.of(context).t(k);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final settings = ref.watch(settingsProvider);
    final built = _build();
    EnergySummary? preview;
    if (built != null) {
      preview = EnergySummary.compute([built], settings.plan);
    }
    final editing = widget.device != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.quick ? l.t('more_calc') : (editing ? l.t('dev_edit') : l.t('dev_add'))),
      ),
      body: Form(
        key: _key,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.t('dev_category'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in DeviceCategory.values)
                ChoiceChip(
                  avatar: Icon(categoryIcon(c), size: 18),
                  label: Text(l.t('cat_${c.name}')),
                  selected: _cat == c,
                  onSelected: (_) => _pickCategory(c),
                ),
            ]),
            const SizedBox(height: 8),
            Text(l.t('dev_defaults_hint'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600)),
            const SizedBox(height: 16),
            if (!widget.quick) ...[
              TextFormField(
                controller: _name,
                maxLength: 50,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l.t('dev_name'), counterText: ''),
                validator: (v) => _v(Validators.name, v),
              ),
              const SizedBox(height: 12),
            ],
            _num(_watts, 'dev_power', Validators.watts),
            _num(_hours, 'dev_hours', Validators.hours),
            _num(_days, 'dev_days', Validators.days),
            _num(_qty, 'dev_qty', Validators.quantity),
            TextFormField(
              controller: _tariff,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  labelText: l.t('dev_tariff'), helperText: l.t('dev_tariff_hint'), helperMaxLines: 2),
              validator: (v) => _v(Validators.optionalTariff, v),
            ),
            const SizedBox(height: 16),
            PremiumCard(
              gradient: Brand.gradient,
              child: preview == null
                  ? Text(l.t('dev_preview_invalid'), style: const TextStyle(color: Colors.white))
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.t('dev_preview'), style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      Row(children: [
                        _pv(l.t('dev_preview_energy'), '${l.n(preview.monthlyKwh)} ${l.t('kwh')}'),
                        _pv(l.t('dev_preview_cost'), '${l.n(preview.monthlyCost, decimals: 2)} ${settings.currency}'),
                        _pv(l.t('dev_preview_daily'), '${l.n(preview.dailyKwh, decimals: 2)} ${l.t('kwh')}'),
                      ]),
                    ]),
            ),
            const SizedBox(height: 8),
            Text(l.t('calc_formula'), style: Theme.of(context).textTheme.bodySmall),
            Text(l.t('calc_cost_formula'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            if (!widget.quick)
              FilledButton.icon(
                  onPressed: _save, icon: const Icon(Icons.check_rounded), label: Text(l.t('dev_save'))),
          ],
        ),
      ),
    );
  }

  Widget _pv(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 2),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16))),
        ]),
      );

  Widget _num(TextEditingController c, String labelKey, String? Function(String?) validator) {
    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: l.t(labelKey)),
        validator: (v) => _v(validator, v),
      ),
    );
  }
}
