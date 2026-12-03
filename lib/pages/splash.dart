import 'package:flutter/material.dart';
import '../l10n.dart';
import '../state.dart';
import 'home.dart';
import 'onboarding.dart';

class SplashGate extends StatefulWidget {
  final AppState st;
  const SplashGate(this.st, {super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.st.data.onboarded ? HomePage(widget.st) : OnboardingPage(widget.st);
    final s = S(widget.st.data.languageCode);
    final scale = CurvedAnimation(parent: _c, curve: Curves.elasticOut);
    final fade = CurvedAnimation(parent: _c, curve: const Interval(0.3, 1.0, curve: Curves.easeIn));
    return Scaffold(
      backgroundColor: const Color(0xFF0B6B3A),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ScaleTransition(
            scale: scale,
            child: const Icon(Icons.notifications_active_rounded, size: 110, color: Colors.white),
          ),
          const SizedBox(height: 16),
          FadeTransition(
            opacity: fade,
            child: Column(children: [
              Text(s.t('app'), style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(s.t('tagline'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 14)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
