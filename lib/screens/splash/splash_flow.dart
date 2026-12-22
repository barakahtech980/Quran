import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../widgets/sky_painters.dart';

/// Three splash screens that advance by themselves. Tap Skip to leave early.
class SplashFlow extends StatefulWidget {
  final VoidCallback onDone;

  const SplashFlow({super.key, required this.onDone});

  @override
  State<SplashFlow> createState() => _SplashFlowState();
}

class _SplashFlowState extends State<SplashFlow> with SingleTickerProviderStateMixin {
  static const _count = 3;
  final PageController _controller = PageController();
  late final AnimationController _anim;
  Timer? _timer;
  int _page = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _timer = Timer.periodic(const Duration(milliseconds: 3200), (_) => _next());
  }

  void _next() {
    if (_page >= _count - 1) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF031A14),
      body: Stack(
        children: [
          PageView(
            controller: _controller,
            onPageChanged: (i) => setState(() => _page = i),
            children: [
              _LogoPage(anim: _anim),
              _ReadPage(anim: _anim),
              _PrayPage(anim: _anim),
            ],
          ),
          Positioned(
            top: 0,
            right: 8,
            child: SafeArea(
              child: TextButton(
                onPressed: _finish,
                child: const Text('Skip', style: TextStyle(color: Colors.white70)),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _count; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 30 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page ? AppTheme.gold : Colors.white30,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared pieces

BoxDecoration _bg(List<Color> colors) => BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
    );

/// Twinkling stars. Only this small layer repaints on every frame.
class _Sky extends StatelessWidget {
  final Animation<double> anim;
  final Color color;

  const _Sky({required this.anim, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: anim,
          builder: (context, _) => CustomPaint(painter: NightSkyPainter(t: anim.value, color: color)),
        ),
      ),
    );
  }
}

class _Shimmer extends StatelessWidget {
  final Animation<double> anim;
  final String text;
  final double size;

  const _Shimmer({required this.anim, required this.text, required this.size});

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.poppins(fontSize: size, fontWeight: FontWeight.w700, color: Colors.white);
    return AnimatedBuilder(
      animation: anim,
      child: Text(text, textAlign: TextAlign.center, style: style),
      builder: (context, child) {
        final shift = -2.0 + 5.0 * anim.value;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(shift, 0),
            end: Alignment(shift + 1.2, 0),
            colors: const [Colors.white, AppTheme.goldLight, Colors.white],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}

Widget _fadeIn({required Widget child, int delayMs = 0, double dy = 22}) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 900 + delayMs),
    curve: Interval(delayMs / (900 + delayMs), 1, curve: Curves.easeOutCubic),
    builder: (context, t, c) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, dy * (1 - t)), child: c),
    ),
    child: child,
  );
}

// ---------------------------------------------------------------------------
// Page 1: logo reveal

class _LogoPage extends StatelessWidget {
  final Animation<double> anim;

  const _LogoPage({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _bg(const [Color(0xFF031A14), Color(0xFF0B6B52)]),
      child: Stack(
        children: [
          _Sky(anim: anim),
          SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.6, end: 1),
                    duration: const Duration(milliseconds: 1300),
                    curve: Curves.elasticOut,
                    builder: (context, s, child) => Transform.scale(scale: s, child: child),
                    child: SizedBox(
                      width: 270,
                      height: 270,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 210,
                            height: 210,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.gold.withOpacity(0.35),
                                  blurRadius: 70,
                                  spreadRadius: 8,
                                ),
                              ],
                            ),
                          ),
                          RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: anim,
                              builder: (context, _) => CustomPaint(
                                size: const Size(270, 270),
                                painter: MandalaPainter(t: anim.value, color: AppTheme.gold.withOpacity(0.9)),
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(38),
                              border: Border.all(color: AppTheme.goldLight, width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.45),
                                  blurRadius: 26,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(35),
                              child: Image.asset(
                                'assets/icons/logo.webp',
                                width: 138,
                                height: 138,
                                cacheWidth: 276,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  _fadeIn(
                    delayMs: 300,
                    child: _Shimmer(anim: anim, text: 'Noor e Quran', size: 34),
                  ),
                  const SizedBox(height: 6),
                  _fadeIn(
                    delayMs: 500,
                    child: Text(
                      'Al Quran-ul-Kareem',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        letterSpacing: 2,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  _fadeIn(
                    delayMs: 800,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        AppConstants.bismillah,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: AppTheme.quran(30, color: AppTheme.goldLight).copyWith(height: 1.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 2: read and understand

class _ReadPage extends StatelessWidget {
  final Animation<double> anim;

  const _ReadPage({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _bg(const [Color(0xFF052E23), Color(0xFF0E7A5C)]),
      child: Stack(
        children: [
          _Sky(anim: anim, color: AppTheme.goldLight),
          SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Only the floating movement is animated; the book is built once.
                  AnimatedBuilder(
                    animation: anim,
                    child: SizedBox(
                      width: 290,
                      height: 230,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 250,
                            height: 150,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(80),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.gold.withOpacity(0.3),
                                  blurRadius: 70,
                                  spreadRadius: 10,
                                ),
                              ],
                            ),
                          ),
                          const _MiniMushaf(),
                        ],
                      ),
                    ),
                    builder: (context, child) {
                      final float = 10 * (1 - (2 * ((anim.value * 3) % 1) - 1).abs());
                      return Transform.translate(offset: Offset(0, -float), child: child);
                    },
                  ),
                  const SizedBox(height: 34),
                  _fadeIn(
                    child: Text(
                      'Read and understand',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _fadeIn(
                    delayMs: 250,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 44),
                      child: Text(
                        '604 mushaf pages with Urdu and English translation',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 15, color: Colors.white70),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _fadeIn(
                    delayMs: 500,
                    child: Text(
                      'ٱقْرَأْ بِٱسْمِ رَبِّكَ ٱلَّذِى خَلَقَ',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: AppTheme.quran(30, color: AppTheme.goldLight).copyWith(height: 1.8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small open Mushaf drawn with widgets.
class _MiniMushaf extends StatelessWidget {
  const _MiniMushaf();

  @override
  Widget build(BuildContext context) {
    Widget page(bool left) {
      return Container(
        width: 112,
        height: 150,
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEF),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(left ? 14 : 3),
            bottomLeft: Radius.circular(left ? 14 : 3),
            topRight: Radius.circular(left ? 3 : 14),
            bottomRight: Radius.circular(left ? 3 : 14),
          ),
          border: Border.all(color: AppTheme.gold, width: 1.5),
        ),
        child: Column(
          children: [
            for (var i = 0; i < 8; i++)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                height: 3,
                width: i == 7 ? 50 : double.infinity,
                decoration: BoxDecoration(
                  color: AppTheme.emerald.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F0D),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.goldLight, width: 2),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 24, offset: const Offset(0, 14)),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [page(true), page(false)]),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 3: listen, pray, reflect

class _PrayPage extends StatelessWidget {
  final Animation<double> anim;

  const _PrayPage({required this.anim});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    return Container(
      decoration: _bg(const [Color(0xFF020F0B), Color(0xFF07382A), Color(0xFF0F7A5A)]),
      child: Stack(
        children: [
          _Sky(anim: anim),
          Positioned(
            top: 90,
            right: 46,
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppTheme.goldLight.withOpacity(0.35), blurRadius: 50, spreadRadius: 6),
                ],
              ),
              child: const Icon(Icons.nightlight_round, size: 74, color: AppTheme.goldLight),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: height * 0.34,
            // Painted once and then reused: the skyline never changes.
            child: RepaintBoundary(child: CustomPaint(painter: MosquePainter(), isComplex: true)),
          ),
          SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  SizedBox(height: height * 0.16),
                  _fadeIn(
                    child: Text(
                      'Listen, pray, reflect',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _fadeIn(
                    delayMs: 250,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 44),
                      child: Text(
                        'Recitation, prayer times, Qibla and Tasbeeh in one place',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 15, color: Colors.white70),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  _fadeIn(
                    delayMs: 500,
                    child: Text(
                      'وَرَتِّلِ ٱلْقُرْءَانَ تَرْتِيلًا',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: AppTheme.quran(32, color: AppTheme.goldLight).copyWith(height: 1.8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
