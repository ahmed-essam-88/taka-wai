import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/common.dart';
import '../data/progress.dart';
import '../domain/challenges.dart';

class ChallengesPage extends ConsumerWidget {
  const ChallengesPage({super.key});

  bool _autoOk(WidgetRef ref, Challenge c) {
    final s = ref.read(realDevicesProvider);
    switch (c.verify) {
      case Verify.autoDevicesAdded:
        return s.length >= 3;
      case Verify.autoUnderTarget:
        final settings = ref.read(settingsProvider);
        // Uses the user's own devices (never demo data).
        final total = s.fold<double>(0, (t, d) => t + d.monthlyKwh);
        return settings.monthlyTargetKwh > 0 && s.isNotEmpty && total <= settings.monthlyTargetKwh;
      case Verify.autoLessonDone:
        final now = DateTime.now();
        final key = periodKey(ChallengeKind.daily, now);
        return ref.read(progressProvider).quizDays.contains(key);
      case Verify.manual:
        return true;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final p = ref.watch(progressProvider);
    final notifier = ref.read(progressProvider.notifier);
    final now = DateTime.now();

    Future<void> tap(Challenge c) async {
      if (!_autoOk(ref, c)) {
        showSnack(context, l.t('ch_auto_failed'));
        return;
      }
      final ok = await notifier.complete(c);
      if (ok && context.mounted) showSnack(context, l.f('ch_completed', {'p': '${c.points}'}));
    }

    Widget group(String titleKey, ChallengeKind k) {
      final items = challengeList.where((c) => c.kind == k).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 14, bottom: 8), child: Text(l.t(titleKey), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        for (final c in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PremiumCard(
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Brand.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                  child: Icon(c.verify == Verify.manual ? Icons.eco_rounded : Icons.verified_rounded, color: Brand.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.t('c_${c.id}'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(l.t('c_${c.id}_d'), style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    Text('+${l.n(c.points, decimals: 0)}', style: const TextStyle(color: Brand.orange, fontWeight: FontWeight.w800, fontSize: 12)),
                  ]),
                ),
                if (notifier.isDone(c, now))
                  const Chip(label: Text('✓'), backgroundColor: Color(0x2221B573), side: BorderSide.none)
                else
                  FilledButton.tonal(
                    onPressed: () => tap(c),
                    child: Text(c.verify == Verify.manual ? l.t('ch_mark_done') : l.t('ch_auto_try')),
                  ),
              ]),
            ),
          ),
      ]);
    }

    final history = [...p.completions]..sort((a, b) => b.at.compareTo(a.at));
    return Scaffold(
      appBar: AppBar(title: Text(l.t('ch_title'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        PremiumCard(
          gradient: Brand.gradient,
          child: Row(children: [
            const Icon(Icons.emoji_events_rounded, color: Brand.orange, size: 40),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('ch_points'), style: const TextStyle(color: Colors.white70)),
              Text(l.n(p.points, decimals: 0), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
            ]),
          ]),
        ),
        const SizedBox(height: 8),
        Text(l.t('ch_self_note'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
        group('ch_daily', ChallengeKind.daily),
        group('ch_weekly', ChallengeKind.weekly),
        group('ch_monthly', ChallengeKind.monthly),
        const SizedBox(height: 14),
        Text(l.t('ch_badges'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final b in badgeList)
            Container(
              width: 104,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.badges.containsKey(b.id) ? Brand.orange.withValues(alpha: 0.14) : Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(children: [
                Icon(p.badges.containsKey(b.id) ? Icons.military_tech_rounded : Icons.lock_outline_rounded,
                    color: p.badges.containsKey(b.id) ? Brand.orange : Colors.grey, size: 30),
                const SizedBox(height: 4),
                Text(l.t(b.id), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                Text(p.badges.containsKey(b.id) ? l.t('ch_unlocked') : l.t('ch_locked'), style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ]),
            ),
        ]),
        const SizedBox(height: 18),
        Text(l.t('ch_history'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (history.isEmpty)
          Text(l.t('ch_history_empty'), style: TextStyle(color: Colors.grey.shade600))
        else
          for (final h in history.take(30))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_circle_rounded, color: Brand.green),
              title: Text(l.t('c_${h.challengeId}')),
              subtitle: Text('${h.at.year}-${h.at.month.toString().padLeft(2, '0')}-${h.at.day.toString().padLeft(2, '0')}'),
              trailing: Text('+${l.n(h.points, decimals: 0)}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
      ]),
    );
  }
}
