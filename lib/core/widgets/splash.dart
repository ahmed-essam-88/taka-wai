import 'package:flutter/material.dart';
import '../constants/brand.dart';
import '../l10n/strings.dart';
import 'brand_mark.dart';

class SplashPage extends StatefulWidget {
  final VoidCallback onDone;
  final Duration duration;
  const SplashPage({super.key, required this.onDone, this.duration = const Duration(milliseconds: 2200)});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.duration, () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Brand.gradient),
        child: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _c, curve: Curves.easeIn),
            child: ScaleTransition(
              scale: Tween(begin: 0.6, end: 1.0).animate(curve),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const BrandMark(size: 120),
                const SizedBox(height: 22),
                Text(l.t('app_name'), style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                const Text('TAKA WAI', style: TextStyle(color: Brand.sky, fontSize: 16, letterSpacing: 4, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Text(l.t('tagline'), style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
