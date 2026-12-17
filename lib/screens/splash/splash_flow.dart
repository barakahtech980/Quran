import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../widgets/star_painter.dart';

class _SplashData {
  final String title;
  final String subtitle;
  final String arabic;
  final IconData icon;
  final List<Color> colors;

  const _SplashData({
    required this.title,
    required this.subtitle,
    required this.arabic,
    required this.icon,
    required this.colors,
  });
}

const _pages = <_SplashData>[
  _SplashData(
    title: 'Noor e Quran',
    subtitle: 'Al Quran-ul-Kareem',
    arabic: AppConstants.bismillah,
    icon: Icons.menu_book_rounded,
    colors: [Color(0xFF0B3D2E), Color(0xFF0B6E4F)],
  ),
  _SplashData(
    title: 'Read and understand',
    subtitle: 'Arabic text with Urdu and English translation',
    arabic: 'ٱقْرَأْ بِٱسْمِ رَبِّكَ ٱلَّذِى خَلَقَ',
    icon: Icons.auto_stories_rounded,
    colors: [Color(0xFF0B6E4F), Color(0xFF127A5B)],
  ),
  _SplashData(
    title: 'Listen, pray, reflect',
    subtitle: 'Recitation, prayer times, Qibla and Tasbeeh in one place',
    arabic: 'وَرَتِّلِ ٱلْقُرْءَانَ تَرْتِيلًا',
    icon: Icons.headphones_rounded,
    colors: [Color(0xFF127A5B), Color(0xFF0B3D2E)],
  ),
];

/// Three splash screens that advance by themselves. Tap Skip to leave early.
class SplashFlow extends StatefulWidget {
  final VoidCallback onDone;

  const SplashFlow({super.key, required this.onDone});

  @override
  State<SplashFlow> createState() => _SplashFlowState();
}

class _SplashFlowState extends State<SplashFlow> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _page = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2800), (_) => _next());
  }

  void _next() {
    if (_page >= _pages.length - 1) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => _SplashPage(data: _pages[i]),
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
                padding: const EdgeInsets.only(bottom: 36),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page ? AppTheme.gold : Colors.white38,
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

class _SplashPage extends StatelessWidget {
  final _SplashData data;

  const _SplashPage({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: data.colors,
        ),
      ),
      child: SafeArea(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 200,
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(200, 200),
                      painter: StarPainter(color: AppTheme.gold),
                    ),
                    Icon(data.icon, size: 68, color: Colors.white),
                  ],
                ),
              ),
              const SizedBox(height: 36),
              Text(
                data.title,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  data.subtitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(fontSize: 16, color: Colors.white70),
                ),
              ),
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    data.arabic,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 28,
                      height: 1.8,
                      color: AppTheme.gold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
