<<<<<<< HEAD
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pfe_test/core/services/update_manager.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
=======
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/core/services/update_manager.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/features/auth/presentation/screens/login_screen.dart';
import 'package:pfe_test/features/auth/presentation/utils/post_sign_in_navigation.dart';
import 'package:provider/provider.dart';

<<<<<<< HEAD
// The logo layers share one 528×414 canvas, so stacking them at the same
// size rebuilds the full logo.
=======
// Vos 5 assets découpés
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
const String assetLogoC = 'assets/icon/logo_c.png';
const String assetLogoChevrons = 'assets/icon/logo_chevrons.png';
const String assetLogoBigChevron = 'assets/icon/logo_big_chevron.png';
const String assetLogoPoint = 'assets/icon/logo_point.png';
const String assetLogoText = 'assets/icon/logo_text.png';

<<<<<<< HEAD
/// Hero tag shared with the logo on the login screen.
const String appLogoHeroTag = 'app-logo';

const _splashBackground = Color(0xFF0B0D1A);
const _slogan = 'LEARN • CODE • GROW';

=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
class AnimatedCodingoSplashScreen extends StatefulWidget {
  const AnimatedCodingoSplashScreen({super.key});

  @override
  State<AnimatedCodingoSplashScreen> createState() =>
      _AnimatedCodingoSplashScreenState();
}

class _AnimatedCodingoSplashScreenState
<<<<<<< HEAD
    extends State<AnimatedCodingoSplashScreen> with TickerProviderStateMixin {
  /// The one-shot intro, start to finish.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  /// Drives the background symbols and the loader; loops forever.
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  Animation<double> _phase(double begin, double end,
          [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(
          parent: _intro, curve: Interval(begin, end, curve: curve));

  // Each part of the logo appears in turn.
  late final _backdrop = _phase(0.0, 0.4);
  late final _c = _phase(0.0, 0.32, Curves.easeOutBack);
  late final _bigChevron = _phase(0.18, 0.42, Curves.easeOutBack);
  late final _typing = _phase(0.36, 0.56, Curves.linear);
  late final _dot = _phase(0.52, 0.70, Curves.bounceOut);
  late final _ripple = _phase(0.66, 0.92, Curves.easeOutCubic);
  late final _wordmark = _phase(0.66, 0.84);
  late final _sloganIn = _phase(0.78, 0.98, Curves.linear);
  late final _loader = _phase(0.9, 1.0);

  bool _navigating = false;
=======
    extends State<AnimatedCodingoSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _mainController;

  late Animation<double> _cScaleAndOpacity;
  late Animation<double> _typingChevrons;
  late Animation<Offset> _textSlideAndOpacity;
  late Animation<double> _loaderOpacity;
  late Animation<double> _sloganOpacity;
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042

  @override
  void initState() {
    super.initState();
<<<<<<< HEAD
    _intro.addStatusListener((status) {
      if (status == AnimationStatus.completed) _decideRouteAfterAnimation();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateManager.checkForUpdate(context);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isAnimating || _intro.isCompleted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      // Reduced motion: show the finished logo and move on.
      _intro.value = 1;
      _decideRouteAfterAnimation();
    } else {
      _intro.forward();
      _ambient.repeat();
    }
  }

  Future<void> _decideRouteAfterAnimation() async {
    if (!mounted || _navigating) return;
    _navigating = true;
=======

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    // 1. Apparition de l'icône (C, grand chevron, point)
    _cScaleAndOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _mainController, curve: Curves.easeOut));

    // 2. Apparition des petits chevrons centraux
    _typingChevrons = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
    ]).animate(CurvedAnimation(parent: _mainController, curve: Curves.linear));

    // 3. Glissement du texte (Slogan inclus dans l'image)
    _textSlideAndOpacity = TweenSequence<Offset>([
      TweenSequenceItem(
          tween: ConstantTween(const Offset(0, 0.35)), weight: 50),
      TweenSequenceItem(
          tween: Tween(begin: const Offset(0, 0.35), end: Offset.zero),
          weight: 20),
    ]).animate(CurvedAnimation(parent: _mainController, curve: Curves.easeOut));

    // 4. Apparition du Loader
    _loaderOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 80),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
    ]).animate(CurvedAnimation(parent: _mainController, curve: Curves.easeIn));
    _sloganOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 70),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
    ]).animate(CurvedAnimation(parent: _mainController, curve: Curves.easeIn));
    _mainController.forward().then((_) {
      if (mounted) {
        _decideRouteAfterAnimation();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateManager.checkForUpdate(context);

    });
  }

  Future<void> _decideRouteAfterAnimation() async {
    if (!mounted) return;
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    await authProvider.initialized;

    if (!mounted) return;

    if (authProvider.status == AuthStatus.unauthenticated) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }
    await navigateAfterSignIn(context);
  }

<<<<<<< HEAD
  @override
  void dispose() {
    _intro.dispose();
    _ambient.dispose();
=======


  @override
  void dispose() {
    _mainController.dispose();
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final size = MediaQuery.sizeOf(context);
    final logoWidth = math.min(size.width * 0.55, 240.0);

    return Scaffold(
      backgroundColor: _splashBackground,
      body: Stack(
        children: [
          // Floating code symbols and a soft glow behind the logo.
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_ambient, _intro]),
                builder: (context, _) => CustomPaint(
                  painter: _BackdropPainter(
                    t: _ambient.value,
                    reveal: _backdrop.value,
                    glow: _ripple.value,
                  ),
                ),
              ),
            ),
          ),
=======
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
<<<<<<< HEAD
                SizedBox(
                  width: logoWidth,
                  height: logoWidth * 414 / 528,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      _RippleRing(animation: _ripple, size: logoWidth),
                      Hero(
                        tag: appLogoHeroTag,
                        // Mid-flight, show the assembled logo image.
                        flightShuttleBuilder: (_, __, ___, ____, _____) =>
                            const Image(
                                image: AssetImage('assets/icon/logo.png')),
                        child: _AssembledLogo(
                          width: logoWidth,
                          c: _c,
                          bigChevron: _bigChevron,
                          typing: _typing,
                          dot: _dot,
                          pulse: _ripple,
=======
                // 1. L'icône reconstruite avec des positions resserrées
                SizedBox(
                  width: 180, // Largeur de la "boîte" du logo
                  height: 160, // Hauteur de la "boîte" du logo
                  child: Stack(
                    clipBehavior: Clip
                        .none, // Permet aux images de déborder un peu si besoin
                    children: [
                      // Le C Bleu (point d'ancrage à gauche)
                      Positioned(
                        left: 0,
                        top: 25,
                        child: FadeTransition(
                          opacity: _cScaleAndOpacity,
                          child: ScaleTransition(
                            scale: _cScaleAndOpacity,
                            child: Image.asset(assetLogoC, width: 170),
                          ),
                        ),
                      ),
                      // Les petits chevrons bleus/oranges (</>) au centre du C
                      Positioned(
                        left: 15, // Rapproché vers la gauche
                        top: 33, // Remonté vers le centre
                        child: FadeTransition(
                          opacity: _typingChevrons,
                          child: Image.asset(assetLogoChevrons, width: 150),
                        ),
                      ),
                      // Le Grand Chevron foncé (>) emboîté à droite
                      Positioned(
                        left: 20, // Fortement rapproché vers la gauche
                        top: 30,
                        child: FadeTransition(
                          opacity: _typingChevrons,
                          child: ScaleTransition(
                            scale: _typingChevrons,
                            child: Image.asset(assetLogoBigChevron, width: 150),
                          ),
                        ),
                      ),
                      // Le Point orange au-dessus du grand chevron
                      Positioned(
                        left: 80, // Aligné avec le haut du grand chevron
                        top: 40,
                        child: FadeTransition(
                          opacity: _typingChevrons,
                          child: ScaleTransition(
                            scale: _typingChevrons,
                            child: Image.asset(assetLogoPoint, width: 90),
                          ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                        ),
                      ),
                    ],
                  ),
                ),
<<<<<<< HEAD
                const SizedBox(height: 18),
                _Wordmark(animation: _wordmark, width: logoWidth * 0.95),
                const SizedBox(height: 14),
                _TypedSlogan(animation: _sloganIn),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom + 64,
            child: FadeTransition(
              opacity: _loader,
              child: Center(child: _LoaderBar(animation: _ambient)),
=======

                // 2. Texte "codingo" glissant
                Transform.translate(
                  offset: const Offset(
                      0, -90), // Ajusté pour ne pas chevaucher le bas du logo
                  child: FadeTransition(
                    opacity: _mainController.drive(Tween(begin: 0.0, end: 1.0)
                        .chain(CurveTween(curve: const Interval(0.5, 0.7)))),
                    child: SlideTransition(
                      position: _textSlideAndOpacity,
                      child: Image.asset(
                        assetLogoText,
                        width: 260,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // 3. Slogan
                FadeTransition(
                  opacity: _sloganOpacity,
                  child: const Text(
                    'LEARN • CODE • GROW',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

          // 3. Loader en bas (Corrigé pour ne plus être coupé)
          Positioned(
            bottom: 80, // Augmenté de 48 à 80 pour éviter la bordure de l'écran
            left: 0,
            right: 0,
            child: Center(
              child: FadeTransition(
                  opacity: _loaderOpacity,
                  child: LoadingAnimationWidget.staggeredDotsWave(
                      color: Colors.white, size: 50)),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
            ),
          ),
        ],
      ),
    );
  }
}
<<<<<<< HEAD

/// The logo, built from its layers as the intro plays.
class _AssembledLogo extends StatelessWidget {
  const _AssembledLogo({
    required this.width,
    required this.c,
    required this.bigChevron,
    required this.typing,
    required this.dot,
    required this.pulse,
  });

  final double width;
  final Animation<double> c;
  final Animation<double> bigChevron;
  final Animation<double> typing;
  final Animation<double> dot;
  final Animation<double> pulse;

  Widget _layer(String asset) => Image.asset(asset, width: width);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([c, bigChevron, typing, dot, pulse]),
      builder: (context, _) {
        // A small "heartbeat" once everything is in place.
        final beat = 1 + 0.06 * math.sin(pulse.value * math.pi);
        return Transform.scale(
          scale: beat,
          child: Stack(
            children: [
              // The C swings in from below while growing.
              Opacity(
                opacity: c.value.clamp(0.0, 1.0),
                child: Transform.rotate(
                  angle: -math.pi / 2 * (1 - c.value),
                  child: Transform.scale(
                    scale: 0.5 + 0.5 * c.value,
                    child: _layer(assetLogoC),
                  ),
                ),
              ),
              // The big chevron slides in from the right.
              Opacity(
                opacity: bigChevron.value.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(width * 0.35 * (1 - bigChevron.value), 0),
                  child: _layer(assetLogoBigChevron),
                ),
              ),
              // "</>" is typed out left to right.
              ClipRect(
                clipper: _RevealClipper(
                  // The symbol spans 26%–71% of the canvas width.
                  from: 0.26,
                  to: 0.71,
                  progress: typing.value,
                ),
                child: _layer(assetLogoChevrons),
              ),
              // The orange dot drops in and bounces.
              Opacity(
                opacity: dot.value > 0 ? 1 : 0,
                child: Transform.translate(
                  offset: Offset(0, -width * 0.45 * (1 - dot.value)),
                  child: _layer(assetLogoPoint),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Reveals a horizontal band of its child from [from] to [to] (fractions
/// of the width), like text being typed.
class _RevealClipper extends CustomClipper<Rect> {
  _RevealClipper(
      {required this.from, required this.to, required this.progress});

  final double from;
  final double to;
  final double progress;

  @override
  Rect getClip(Size size) {
    final right = size.width * (from + (to - from) * progress);
    return Rect.fromLTRB(0, 0, progress >= 1 ? size.width : right, size.height);
  }

  @override
  bool shouldReclip(_RevealClipper old) => old.progress != progress;
}

/// A ring of light that expands out of the logo and fades.
class _RippleRing extends StatelessWidget {
  const _RippleRing({required this.animation, required this.size});

  final Animation<double> animation;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        if (t <= 0 || t >= 1) return const SizedBox.shrink();
        final d = size * (0.6 + 0.9 * t);
        return IgnorePointer(
          child: Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.accentColor.withValues(alpha: 0.5 * (1 - t)),
                width: 2 + 6 * (1 - t),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The "codingo" wordmark, cropped from its padded image, rising into place.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.animation, required this.width});

  final Animation<double> animation;
  final double width;

  // Visible area of logo_text.png (1024×1024): x 168–886, y 573–760.
  static const _cropW = 718 / 1024;
  static const _cropH = 187 / 1024;
  static const _cropAlignment = Alignment(0.098, 0.369);

  Widget _cropped(double imageWidth) => ClipRect(
        child: Align(
          alignment: _cropAlignment,
          widthFactor: _cropW,
          heightFactor: _cropH,
          child: Image.asset(assetLogoText, width: imageWidth),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final imageWidth = width / _cropW;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Opacity(
        opacity: animation.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - animation.value)),
          child: child,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // A blurred white copy of the letters behind them keeps the navy
          // "co" readable on the dark backdrop.
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                  Colors.white.withValues(alpha: 0.45), BlendMode.srcIn),
              child: _cropped(imageWidth),
            ),
          ),
          _cropped(imageWidth),
        ],
      ),
    );
  }
}

/// The slogan typed letter by letter, with a blinking cursor while typing.
class _TypedSlogan extends StatelessWidget {
  const _TypedSlogan({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final shown = (_slogan.length * animation.value).round();
        final typing = animation.value > 0 && animation.value < 1;
        return Text.rich(
          TextSpan(children: [
            TextSpan(
              text: _slogan.substring(0, shown),
              style: TextStyle(
                shadows: typing
                    ? const [
                        Shadow(color: AppTheme.accentColor, blurRadius: 12)
                      ]
                    : null,
              ),
            ),
            // Keeps the line's width stable while typing.
            TextSpan(
              text: _slogan.substring(shown),
              style: const TextStyle(color: Colors.transparent),
            ),
          ]),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 13,
            letterSpacing: 3,
            fontWeight: FontWeight.w600,
          ),
        );
      },
    );
  }
}

/// A slim bar with a brand-coloured highlight sweeping across it.
class _LoaderBar extends StatelessWidget {
  const _LoaderBar({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 4,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            // 12 s controller: sweep about every 1.2 s.
            final t = (animation.value * 10) % 1;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                gradient: LinearGradient(
                  begin: Alignment(-3 + 4 * t, 0),
                  end: Alignment(-1 + 4 * t, 0),
                  colors: [
                    Colors.white.withValues(alpha: 0.08),
                    AppTheme.accentColor,
                    AppTheme.primaryColor,
                    Colors.white.withValues(alpha: 0.08),
                  ],
                  stops: const [0, 0.45, 0.55, 1],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Dark gradient with a glow behind the logo and code symbols drifting up.
class _BackdropPainter extends CustomPainter {
  _BackdropPainter({required this.t, required this.reveal, required this.glow});

  /// Loop position (0–1) of the drifting symbols.
  final double t;

  /// Fades the symbols and glow in at the start (0–1).
  final double reveal;

  /// Brightens the glow when the logo completes (0–1).
  final double glow;

  static const _symbols = ['</>', '{ }', ';', '( )', '=>', '[ ]', '#', '&&'];

  static final _particles = List.generate(18, (i) {
    final r = math.Random(i * 31 + 7);
    return (
      x: r.nextDouble(),
      y: r.nextDouble(),
      speed: 0.4 + r.nextDouble() * 0.8,
      size: 12 + r.nextDouble() * 14,
      sway: r.nextDouble() * math.pi * 2,
      symbol: _symbols[i % _symbols.length],
      color: i.isEven ? AppTheme.primaryColor : AppTheme.accentColor,
    );
  });

  static final _painters = <String, TextPainter>{};

  TextPainter _text(String symbol, double size, Color color, double alpha) {
    final key =
        '$symbol|${size.round()}|${color.toARGB32()}|${(alpha * 20).round()}';
    return _painters.putIfAbsent(key, () {
      return TextPainter(
        text: TextSpan(
          text: symbol,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: size,
            fontWeight: FontWeight.w700,
            color: color.withValues(alpha: (alpha * 20).round() / 20),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14123A), _splashBackground, Color(0xFF071425)],
        ).createShader(rect),
    );

    // Glow behind the logo.
    final center = Offset(size.width / 2, size.height * 0.44);
    final glowRadius = size.width * (0.55 + 0.15 * glow);
    canvas.drawCircle(
      center,
      glowRadius,
      Paint()
        ..shader = RadialGradient(colors: [
          AppTheme.primaryColor.withValues(alpha: 0.35 * reveal + 0.15 * glow),
          AppTheme.primaryColor.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
    );

    // Symbols drift upward and wrap around.
    for (final p in _particles) {
      final y = ((p.y - t * p.speed) % 1.0) * (size.height + 60) - 30;
      final x = p.x * size.width + math.sin(t * math.pi * 4 + p.sway) * 12;
      // Fade near the top and bottom edges.
      final edge = (math.min(y, size.height - y) / 120).clamp(0.0, 1.0);
      final alpha = 0.16 * reveal * edge;
      if (alpha <= 0.01) continue;
      final painter = _text(p.symbol, p.size, p.color, alpha);
      painter.paint(canvas, Offset(x - painter.width / 2, y));
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.t != t || old.reveal != reveal || old.glow != glow;
}
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
