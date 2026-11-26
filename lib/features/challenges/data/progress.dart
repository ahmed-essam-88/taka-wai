import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/providers.dart';
import '../domain/challenges.dart';

class Completion {
  final String challengeId;
  final String periodKey;
  final int points;
  final DateTime at;
  const Completion(this.challengeId, this.periodKey, this.points, this.at);
  Map<String, dynamic> toJson() => {
        'id': challengeId,
        'key': periodKey,
        'points': points,
        'at': at.toIso8601String()
      };
  factory Completion.fromJson(Map<String, dynamic> j) => Completion(
      j['id'] as String,
      j['key'] as String,
      (j['points'] as num).toInt(),
      DateTime.parse(j['at'] as String));
}

class Progress {
  final List<Completion> completions;
  final Map<String, int> quizBest; // lessonId -> best score (0..total)
  final Map<String, int> quizTotal;
  final Map<String, DateTime> badges; // badgeId -> unlockedAt
  final Set<String> lessonsRead;
  final Set<String> quizDays; // daily period keys with a finished quiz
  const Progress({
    this.completions = const [],
    this.quizBest = const {},
    this.quizTotal = const {},
    this.badges = const {},
    this.lessonsRead = const {},
    this.quizDays = const {},
  });

  int get points =>
      completions.fold(0, (s, c) => s + c.points) +
      quizBest.values.fold(0, (s, v) => s + v * 5);

  Map<String, dynamic> toJson() => {
        'completions': completions.map((c) => c.toJson()).toList(),
        'quizBest': quizBest,
        'quizTotal': quizTotal,
        'badges': badges.map((k, v) => MapEntry(k, v.toIso8601String())),
        'read': lessonsRead.toList(),
        'quizDays': quizDays.toList(),
      };

  factory Progress.fromJson(Map<String, dynamic> j) => Progress(
        completions: ((j['completions'] as List?) ?? [])
            .map((e) => Completion.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        quizBest: Map<String, int>.from(
            ((j['quizBest'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt()))),
        quizTotal: Map<String, int>.from(
            ((j['quizTotal'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt()))),
        badges: ((j['badges'] as Map?) ?? {})
            .map((k, v) => MapEntry(k as String, DateTime.parse(v as String))),
        lessonsRead: ((j['read'] as List?) ?? []).cast<String>().toSet(),
        quizDays: ((j['quizDays'] as List?) ?? []).cast<String>().toSet(),
      );
}

String periodKey(ChallengeKind k, DateTime d) {
  switch (k) {
    case ChallengeKind.daily:
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    case ChallengeKind.weekly:
      // ISO-like week: year + week number counted from Jan 1 (Monday start).
      final start = DateTime(d.year, 1, 1);
      final dayOfYear = d.difference(start).inDays;
      final week = ((dayOfYear + start.weekday - 1) / 7).floor() + 1;
      return '${d.year}-W${week.toString().padLeft(2, '0')}';
    case ChallengeKind.monthly:
      return '${d.year}-${d.month.toString().padLeft(2, '0')}';
  }
}

class ProgressNotifier extends Notifier<Progress> {
  @override
  Progress build() {
    final raw = ref.read(storeProvider).progress.get('state');
    if (raw == null) return const Progress();
    try {
      return Progress.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return const Progress();
    }
  }

  bool isDone(Challenge c, DateTime now) {
    final key = periodKey(c.kind, now);
    return state.completions.any((x) => x.challengeId == c.id && x.periodKey == key);
  }

  Future<bool> complete(Challenge c, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    if (isDone(c, t)) return false;
    final next = Progress(
      completions: [
        ...state.completions,
        Completion(c.id, periodKey(c.kind, t), c.points, t)
      ],
      quizBest: state.quizBest,
      quizTotal: state.quizTotal,
      badges: state.badges,
      lessonsRead: state.lessonsRead,
    );
    await _save(_withBadges(next, t));
    return true;
  }

  Future<void> markLessonRead(String id) async {
    if (state.lessonsRead.contains(id)) return;
    await _save(Progress(
      completions: state.completions,
      quizBest: state.quizBest,
      quizTotal: state.quizTotal,
      badges: state.badges,
      lessonsRead: {...state.lessonsRead, id},
      quizDays: state.quizDays,
    ));
  }

  Future<void> recordQuiz(String lessonId, int score, int total,
      {DateTime? now}) async {
    final t = now ?? DateTime.now();
    final best = state.quizBest[lessonId] ?? -1;
    final next = Progress(
      completions: state.completions,
      quizBest: {...state.quizBest, lessonId: score > best ? score : best},
      quizTotal: {...state.quizTotal, lessonId: total},
      badges: state.badges,
      lessonsRead: {...state.lessonsRead, lessonId},
      quizDays: {...state.quizDays, periodKey(ChallengeKind.daily, t)},
    );
    await _save(_withBadges(next, t));
  }

  Progress _withBadges(Progress p, DateTime t) {
    final b = Map<String, DateTime>.from(p.badges);
    void unlock(String id) => b.putIfAbsent(id, () => t);
    final pts = p.points;
    if (p.completions.isNotEmpty) unlock('b_first');
    for (final d in badgeList) {
      if (d.needPoints > 0 && pts >= d.needPoints) unlock(d.id);
    }
    if (p.quizBest.entries.any((e) => e.value > 0 && e.value == p.quizTotal[e.key])) {
      unlock('b_quiz');
    }
    final days = p.completions
        .map((c) => '${c.at.year}-${c.at.month}-${c.at.day}')
        .toSet();
    if (days.length >= 3) unlock('b_streak3');
    return Progress(
        completions: p.completions,
        quizBest: p.quizBest,
        quizTotal: p.quizTotal,
        badges: b,
        lessonsRead: p.lessonsRead,
        quizDays: p.quizDays);
  }

  Future<void> _save(Progress p) async {
    state = p;
    await ref.read(storeProvider).progress.put('state', jsonEncode(p.toJson()));
  }
}

final progressProvider =
    NotifierProvider<ProgressNotifier, Progress>(ProgressNotifier.new);
