class TariffTier {
  /// Upper bound of this tier in kWh per month. Null means "everything above".
  final double? upToKwh;
  final double price;
  const TariffTier(this.upToKwh, this.price);

  Map<String, dynamic> toJson() => {'upTo': upToKwh, 'price': price};
  factory TariffTier.fromJson(Map<String, dynamic> j) => TariffTier(
      (j['upTo'] as num?)?.toDouble(), (j['price'] as num).toDouble());
}

/// Electricity price per kWh. Either a flat price or progressive tiers.
/// Nothing is hardcoded: the user supplies every value.
class TariffPlan {
  final double flat;
  final List<TariffTier> tiers;
  const TariffPlan({required this.flat, this.tiers = const []});

  bool get isTiered => tiers.isNotEmpty;

  double cost(double kwh) {
    if (kwh.isNaN || kwh.isInfinite || kwh <= 0) return 0;
    if (!isTiered) return kwh * flat;
    var remaining = kwh;
    var prev = 0.0;
    var total = 0.0;
    for (final t in tiers) {
      final cap = t.upToKwh;
      if (cap == null) {
        total += remaining * t.price;
        remaining = 0;
        break;
      }
      final span = (cap - prev).clamp(0, double.infinity).toDouble();
      final used = remaining < span ? remaining : span;
      total += used * t.price;
      remaining -= used;
      prev = cap > prev ? cap : prev;
      if (remaining <= 0) break;
    }
    if (remaining > 0) total += remaining * tiers.last.price;
    return total;
  }

  double averageRate(double kwh) => kwh <= 0 ? (isTiered ? tiers.first.price : flat) : cost(kwh) / kwh;
}
