import '../../energy_calculator/domain/tariff.dart';

enum ThemePref { system, light, dark }

class AppSettings {
  final String lang; // 'ar' | 'en'
  final ThemePref theme;
  final double flatTariff;
  final List<TariffTier> tiers;
  final bool tariffConfigured;
  final String currency;
  final double monthlyTargetKwh; // 0 = no target
  final String profileName;
  final bool demoMode;
  final bool notifDaily;
  final bool notifWeekly;
  final bool notifTarget;
  final bool notifChallenge;
  final int notifHour;
  final int notifMinute;

  const AppSettings({
    this.lang = 'ar',
    this.theme = ThemePref.system,
    this.flatTariff = 1.0,
    this.tiers = const [],
    this.tariffConfigured = false,
    this.currency = 'EGP',
    this.monthlyTargetKwh = 0,
    this.profileName = '',
    this.demoMode = false,
    this.notifDaily = false,
    this.notifWeekly = false,
    this.notifTarget = false,
    this.notifChallenge = false,
    this.notifHour = 20,
    this.notifMinute = 0,
  });

  TariffPlan get plan => TariffPlan(flat: flatTariff, tiers: tiers);

  AppSettings copyWith({
    String? lang,
    ThemePref? theme,
    double? flatTariff,
    List<TariffTier>? tiers,
    bool? tariffConfigured,
    String? currency,
    double? monthlyTargetKwh,
    String? profileName,
    bool? demoMode,
    bool? notifDaily,
    bool? notifWeekly,
    bool? notifTarget,
    bool? notifChallenge,
    int? notifHour,
    int? notifMinute,
  }) =>
      AppSettings(
        lang: lang ?? this.lang,
        theme: theme ?? this.theme,
        flatTariff: flatTariff ?? this.flatTariff,
        tiers: tiers ?? this.tiers,
        tariffConfigured: tariffConfigured ?? this.tariffConfigured,
        currency: currency ?? this.currency,
        monthlyTargetKwh: monthlyTargetKwh ?? this.monthlyTargetKwh,
        profileName: profileName ?? this.profileName,
        demoMode: demoMode ?? this.demoMode,
        notifDaily: notifDaily ?? this.notifDaily,
        notifWeekly: notifWeekly ?? this.notifWeekly,
        notifTarget: notifTarget ?? this.notifTarget,
        notifChallenge: notifChallenge ?? this.notifChallenge,
        notifHour: notifHour ?? this.notifHour,
        notifMinute: notifMinute ?? this.notifMinute,
      );

  Map<String, dynamic> toJson() => {
        'lang': lang,
        'theme': theme.name,
        'flat': flatTariff,
        'tiers': tiers.map((t) => t.toJson()).toList(),
        'tariffConfigured': tariffConfigured,
        'currency': currency,
        'target': monthlyTargetKwh,
        'name': profileName,
        'demo': demoMode,
        'nDaily': notifDaily,
        'nWeekly': notifWeekly,
        'nTarget': notifTarget,
        'nChal': notifChallenge,
        'nHour': notifHour,
        'nMin': notifMinute,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        lang: (j['lang'] as String?) == 'en' ? 'en' : 'ar',
        theme: ThemePref.values.firstWhere((t) => t.name == j['theme'],
            orElse: () => ThemePref.system),
        flatTariff: (j['flat'] as num?)?.toDouble() ?? 1.0,
        tiers: ((j['tiers'] as List?) ?? [])
            .map((e) => TariffTier.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        tariffConfigured: j['tariffConfigured'] as bool? ?? false,
        currency: j['currency'] as String? ?? 'EGP',
        monthlyTargetKwh: (j['target'] as num?)?.toDouble() ?? 0,
        profileName: j['name'] as String? ?? '',
        demoMode: j['demo'] as bool? ?? false,
        notifDaily: j['nDaily'] as bool? ?? false,
        notifWeekly: j['nWeekly'] as bool? ?? false,
        notifTarget: j['nTarget'] as bool? ?? false,
        notifChallenge: j['nChal'] as bool? ?? false,
        notifHour: (j['nHour'] as num?)?.toInt().clamp(0, 23) ?? 20,
        notifMinute: (j['nMin'] as num?)?.toInt().clamp(0, 59) ?? 0,
      );
}
