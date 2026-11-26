import '../../../core/l10n/strings.dart';
import '../../smart_analysis/domain/analysis_engine.dart';

class RecText {
  final String title;
  final String body;
  final String action;
  const RecText(this.title, this.body, this.action);
}

RecText renderRec(L l, Recommendation r) {
  final k = r.kind.name;
  final args = <String, String>{
    'device': r.deviceName ?? '',
    'hours': l.n(r.params['hours'] ?? 0),
    'kwh': l.n(r.savingsKwh > 0 ? r.savingsKwh : (r.params['kwh'] ?? 0), decimals: 0),
    'share': l.n(r.params['share'] ?? 0, decimals: 0),
    'excess': l.n(r.params['excess'] ?? 0, decimals: 0),
    'left': l.n(r.params['left'] ?? 0, decimals: 0),
    'limit': l.n(r.params['limit'] ?? 0, decimals: 0),
  };
  return RecText(
    l.f('rec_${k}_title', args),
    l.f('rec_${k}_body', args),
    l.f('rec_${k}_action', args),
  );
}
