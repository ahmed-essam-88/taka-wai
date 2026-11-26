import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/widgets/common.dart';
import '../../challenges/data/progress.dart';
import '../domain/academy_content.dart';

IconData _catIcon(String c) => {
      'saving': Icons.savings_rounded,
      'efficiency': Icons.speed_rounded,
      'renewable': Icons.wb_sunny_rounded,
      'environment': Icons.public_rounded,
    }[c]!;

class AcademyPage extends ConsumerWidget {
  const AcademyPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final p = ref.watch(progressProvider);
    final done = lessons.where((x) => p.quizTotal.containsKey(x.id)).length;
    return Scaffold(
      appBar: AppBar(title: Text(l.t('ac_title'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        PremiumCard(
          gradient: Brand.gradient,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.t('ac_progress'), style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 6),
            Text(l.f('ac_done_lessons', {'d': l.n(done, decimals: 0), 't': l.n(lessons.length, decimals: 0)}),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: done / lessons.length, minHeight: 8, color: Brand.green, backgroundColor: Colors.white24),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        for (final ls in lessons) ...[
          PremiumCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LessonPage(lesson: ls))),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Brand.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                child: Icon(_catIcon(ls.category), color: Brand.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(ls.title.of(l.ar), style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (p.quizBest.containsKey(ls.id))
                    Text(l.f('ac_best', {'s': l.n(p.quizBest[ls.id]!, decimals: 0), 't': l.n(p.quizTotal[ls.id] ?? ls.quiz.length, decimals: 0)}),
                        style: const TextStyle(fontSize: 12, color: Brand.green)),
                ]),
              ),
              Icon(l.ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded),
            ]),
          ),
          const SizedBox(height: 10),
        ],
      ]),
    );
  }
}

class LessonPage extends ConsumerWidget {
  final Lesson lesson;
  const LessonPage({super.key, required this.lesson});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title.of(l.ar))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final para in lesson.paragraphs)
          Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(para.of(l.ar), style: const TextStyle(fontSize: 16, height: 1.8))),
        const SizedBox(height: 8),
        FilledButton.icon(
          icon: const Icon(Icons.quiz_rounded),
          label: Text(l.t('ac_start_quiz')),
          onPressed: () {
            ref.read(progressProvider.notifier).markLessonRead(lesson.id);
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => QuizPage(lesson: lesson)));
          },
        ),
      ]),
    );
  }
}

class QuizPage extends ConsumerStatefulWidget {
  final Lesson lesson;
  const QuizPage({super.key, required this.lesson});
  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  int _i = 0;
  int? _picked;
  int _score = 0;
  bool _finished = false;
  final List<bool> _results = [];

  void _next() {
    final q = widget.lesson.quiz[_i];
    final ok = _picked == q.correct;
    _results.add(ok);
    if (ok) _score++;
    if (_i == widget.lesson.quiz.length - 1) {
      ref.read(progressProvider.notifier).recordQuiz(widget.lesson.id, _score, widget.lesson.quiz.length);
      setState(() => _finished = true);
    } else {
      setState(() {
        _i++;
        _picked = null;
      });
    }
  }

  void _retry() => setState(() {
        _i = 0;
        _picked = null;
        _score = 0;
        _finished = false;
        _results.clear();
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final quiz = widget.lesson.quiz;
    if (_finished) {
      final perfect = _score == quiz.length;
      return Scaffold(
        appBar: AppBar(title: Text(l.t('ac_quiz'))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Icon(perfect ? Icons.emoji_events_rounded : Icons.school_rounded, size: 72, color: perfect ? Brand.orange : Brand.blue),
          const SizedBox(height: 12),
          Text(l.f('ac_score', {'s': l.n(_score, decimals: 0), 't': l.n(quiz.length, decimals: 0)}),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          if (perfect) Text(l.t('ac_perfect'), textAlign: TextAlign.center, style: const TextStyle(color: Brand.green, fontWeight: FontWeight.w700))
          else Text(l.t('ac_review'), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          for (var i = 0; i < quiz.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PremiumCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(_results[i] ? Icons.check_circle_rounded : Icons.cancel_rounded, color: _results[i] ? Brand.green : Brand.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(quiz[i].question.of(l.ar), style: const TextStyle(fontWeight: FontWeight.w700))),
                  ]),
                  const SizedBox(height: 6),
                  Text(quiz[i].options[quiz[i].correct].of(l.ar), style: const TextStyle(color: Brand.green, fontWeight: FontWeight.w700)),
                  Text(quiz[i].explanation.of(l.ar), style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5)),
                ]),
              ),
            ),
          FilledButton(onPressed: _retry, child: Text(l.t('ac_retry'))),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.t('close'))),
        ]),
      );
    }
    final q = quiz[_i];
    return Scaffold(
      appBar: AppBar(title: Text('${l.t('ac_quiz')} ${l.n(_i + 1, decimals: 0)}/${l.n(quiz.length, decimals: 0)}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        LinearProgressIndicator(value: (_i + 1) / quiz.length, color: Brand.blue, minHeight: 6, borderRadius: BorderRadius.circular(6)),
        const SizedBox(height: 18),
        Text(q.question.of(l.ar), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.6)),
        const SizedBox(height: 14),
        for (var o = 0; o < q.options.length; o++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PremiumCard(
              onTap: _picked == null ? () => setState(() => _picked = o) : null,
              child: Row(children: [
                Icon(
                  _picked == null
                      ? Icons.radio_button_unchecked_rounded
                      : (o == q.correct ? Icons.check_circle_rounded : (o == _picked ? Icons.cancel_rounded : Icons.radio_button_unchecked_rounded)),
                  color: _picked == null ? Colors.grey : (o == q.correct ? Brand.green : (o == _picked ? Brand.red : Colors.grey)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(q.options[o].of(l.ar))),
              ]),
            ),
          ),
        if (_picked != null) ...[
          Text(_picked == q.correct ? l.t('ac_correct') : l.t('ac_wrong'),
              style: TextStyle(fontWeight: FontWeight.w800, color: _picked == q.correct ? Brand.green : Brand.red)),
          Text(q.explanation.of(l.ar), style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 14),
          FilledButton(onPressed: _next, child: Text(_i == quiz.length - 1 ? l.t('ac_finish') : l.t('ac_next'))),
        ],
      ]),
    );
  }
}
