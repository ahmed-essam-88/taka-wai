enum DeviceCategory {
  airConditioner,
  refrigerator,
  television,
  washingMachine,
  heater,
  fan,
  laptop,
  desktop,
  lighting,
  waterHeater,
  other,
}

/// Typical default values used to prefill the form. These are only starting
/// points the user edits, never presented as measurements.
class CategoryDefaults {
  final double watts;
  final double hours;
  final int days;
  const CategoryDefaults(this.watts, this.hours, this.days);
}

const Map<DeviceCategory, CategoryDefaults> categoryDefaults = {
  DeviceCategory.airConditioner: CategoryDefaults(1500, 8, 30),
  DeviceCategory.refrigerator: CategoryDefaults(150, 24, 30),
  DeviceCategory.television: CategoryDefaults(100, 5, 30),
  DeviceCategory.washingMachine: CategoryDefaults(500, 1, 12),
  DeviceCategory.heater: CategoryDefaults(2000, 3, 30),
  DeviceCategory.fan: CategoryDefaults(60, 8, 30),
  DeviceCategory.laptop: CategoryDefaults(60, 6, 30),
  DeviceCategory.desktop: CategoryDefaults(250, 6, 30),
  DeviceCategory.lighting: CategoryDefaults(10, 6, 30),
  DeviceCategory.waterHeater: CategoryDefaults(2000, 2, 30),
  DeviceCategory.other: CategoryDefaults(100, 1, 30),
};

class Device {
  final String id;
  final String name;
  final DeviceCategory category;
  final double watts;
  final double dailyHours;
  final int monthlyDays;
  final int quantity;
  final double? customTariff;

  const Device({
    required this.id,
    required this.name,
    required this.category,
    required this.watts,
    required this.dailyHours,
    required this.monthlyDays,
    required this.quantity,
    this.customTariff,
  });

  /// Monthly Energy (kWh) = (Power x Daily Hours x Monthly Days x Quantity) / 1000
  double get monthlyKwh =>
      EnergyCalculator.monthlyKwh(watts, dailyHours, monthlyDays, quantity);

  Device copyWith({
    String? name,
    DeviceCategory? category,
    double? watts,
    double? dailyHours,
    int? monthlyDays,
    int? quantity,
    double? customTariff,
    bool clearTariff = false,
  }) =>
      Device(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        watts: watts ?? this.watts,
        dailyHours: dailyHours ?? this.dailyHours,
        monthlyDays: monthlyDays ?? this.monthlyDays,
        quantity: quantity ?? this.quantity,
        customTariff: clearTariff ? null : (customTariff ?? this.customTariff),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'watts': watts,
        'dailyHours': dailyHours,
        'monthlyDays': monthlyDays,
        'quantity': quantity,
        'customTariff': customTariff,
      };

  factory Device.fromJson(Map<String, dynamic> j) => Device(
        id: j['id'] as String,
        name: j['name'] as String,
        category: DeviceCategory.values.firstWhere(
            (c) => c.name == j['category'],
            orElse: () => DeviceCategory.other),
        watts: (j['watts'] as num).toDouble(),
        dailyHours: (j['dailyHours'] as num).toDouble(),
        monthlyDays: (j['monthlyDays'] as num).toInt(),
        quantity: (j['quantity'] as num).toInt(),
        customTariff: (j['customTariff'] as num?)?.toDouble(),
      );
}

class EnergyCalculator {
  /// Returns 0 for any invalid (negative / non-finite) input so a bad value
  /// can never produce a negative or NaN total.
  static double monthlyKwh(
      double watts, double dailyHours, int monthlyDays, int quantity) {
    final values = [watts, dailyHours, monthlyDays.toDouble(), quantity.toDouble()];
    if (values.any((v) => v.isNaN || v.isInfinite || v < 0)) return 0;
    return (watts * dailyHours * monthlyDays * quantity) / 1000;
  }
}
