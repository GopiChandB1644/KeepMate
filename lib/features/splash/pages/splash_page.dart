import 'dart:async';
import 'dart:math' as math;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/localization/app_strings.dart';

/// Flagship 3D animated launch splash screen showcasing KeepRemind's brand crest,
/// counter-rotating 3D orbital rings, depth-sorted category tokens, and smooth
/// transition into the home workspace.
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.displayDuration = const Duration(milliseconds: 2450),
    this.onCompleted,
  });

  /// Total time the splash holds before starting its exit transition.
  final Duration displayDuration;

  /// Optional override callback invoked when the splash finishes (useful in tests).
  final VoidCallback? onCompleted;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _orbitController;
  late final AnimationController _exitController;
  Timer? _navigationTimer;
  bool _hasCompleted = false;

  late final Animation<double> _crestScale;
  late final Animation<double> _crestTiltY;
  late final Animation<double> _crestTiltX;
  late final Animation<double> _checkProgress;
  late final Animation<double> _raysProgress;
  late final Animation<double> _sheenProgress;
  late final Animation<double> _orbitAppear;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _wordmarkSlide;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _exitScale;
  late final Animation<double> _exitOpacity;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    );

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6500),
    )..repeat();

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _crestScale = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.48, curve: Curves.easeOutBack),
    );

    _crestTiltY = Tween<double>(begin: -0.72, end: 0.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _crestTiltX = Tween<double>(begin: 0.42, end: 0.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _checkProgress = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.24, 0.62, curve: Curves.easeOutCubic),
    );

    _raysProgress = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.45, 0.72, curve: Curves.easeOutBack),
    );

    _sheenProgress = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.55, 0.92, curve: Curves.easeInOutCubic),
    );

    _orbitAppear = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.20, 0.78, curve: Curves.easeOutCubic),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.42, 0.76, curve: Curves.easeOut),
    );

    _wordmarkSlide = Tween<double>(begin: 22.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.42, 0.78, curve: Curves.easeOutExpo),
      ),
    );

    _taglineOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.62, 0.94, curve: Curves.easeOut),
    );

    _exitScale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOutCubic),
    );

    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeOut),
    );

    _introController.forward();

    _navigationTimer = Timer(widget.displayDuration, _finishSplash);
  }

  Future<void> _finishSplash() async {
    if (_hasCompleted || !mounted) return;
    _hasCompleted = true;

    await _exitController.forward();
    if (!mounted) return;

    if (widget.onCompleted != null) {
      widget.onCompleted!.call();
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.go(AppRoutes.home);
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _introController.dispose();
    _orbitController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Re-subscribe cleanly so locale changes inside tests update immediately
    EasyLocalization.of(context)?.locale;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _introController,
          _orbitController,
          _exitController,
        ]),
        builder: (context, _) {
          final orbitPhase = _orbitController.value * 2 * math.pi;

          return FadeTransition(
            opacity: _exitOpacity,
            child: Transform.scale(
              scale: _exitScale.value,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Atmospheric 3D background, bottom cyan wave & drifting particles
                  CustomPaint(
                    painter: _SplashBackdropPainter(
                      isDark: isDark,
                      introProgress: _introController.value,
                      orbitPhase: orbitPhase,
                    ),
                  ),

                  // 2. Centered hero composition
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const Spacer(flex: 2),

                          // 3D Gyroscope + Z-sorted orbital badges + extruded glass crest
                          _build3dHeroStage(isDark: isDark, phase: orbitPhase),

                          const SizedBox(height: 28),

                          // Staged 3D wordmark & spark accents
                          _buildWordmark(isDark: isDark),

                          const SizedBox(height: 10),

                          // Localized tagline
                          Opacity(
                            opacity: _taglineOpacity.value,
                            child: Text(
                              AppStrings.appTagline.trSafe(),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                                letterSpacing: 0.15,
                                color: isDark
                                    ? const Color(0xFFCBD5E1)
                                    : const Color(0xFF475569),
                              ),
                            ),
                          ),

                          const Spacer(flex: 2),

                          // Bottom category prism indicator & shimmer progress bar
                          _buildBottomIndicator(isDark: isDark),

                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _build3dHeroStage({required bool isDark, required double phase}) {
    final orbitScale = _orbitAppear.value;
    final hoverY = math.sin(phase) * 5.0 * orbitScale;
    final ambientTiltY = math.sin(phase) * 0.08 * orbitScale;
    final ambientTiltX = math.cos(phase) * 0.05 * orbitScale;

    final tokens = <_OrbitalTokenData>[
      _OrbitalTokenData(
        icon: Icons.receipt_long_rounded,
        color: AppColors.lifePocketColor,
        baseAngle: 0.25,
        radiusX: 112,
        radiusY: 44,
        tiltZ: -0.22,
      ),
      _OrbitalTokenData(
        icon: Icons.eco_rounded,
        color: AppColors.freshCheckColor,
        baseAngle: 0.25 + math.pi * 0.5,
        radiusX: 112,
        radiusY: 44,
        tiltZ: 0.22,
      ),
      _OrbitalTokenData(
        icon: Icons.badge_rounded,
        color: AppColors.docAlertColor,
        baseAngle: 0.25 + math.pi,
        radiusX: 112,
        radiusY: 44,
        tiltZ: -0.22,
      ),
      _OrbitalTokenData(
        icon: Icons.medication_rounded,
        color: AppColors.medicineCareColor,
        baseAngle: 0.25 + math.pi * 1.5,
        radiusX: 112,
        radiusY: 44,
        tiltZ: 0.22,
      ),
    ];

    final evaluatedTokens = tokens.map((token) {
      final angle = token.baseAngle + phase;
      final depth = math.sin(angle); // -1 (far back) .. +1 (front)
      final rawX = math.cos(angle) * token.radiusX * orbitScale;
      final rawY = depth * token.radiusY * orbitScale;
      // Rotate orbital plane slightly for dynamic 3D gyroscope feel
      final x = rawX * math.cos(token.tiltZ) - rawY * math.sin(token.tiltZ);
      final y = rawX * math.sin(token.tiltZ) + rawY * math.cos(token.tiltZ);
      return _EvaluatedToken(token: token, x: x, y: y, depth: depth);
    }).toList()
      ..sort((a, b) => a.depth.compareTo(b.depth));

    final backTokens = evaluatedTokens.where((t) => t.depth < 0).toList();
    final frontTokens = evaluatedTokens.where((t) => t.depth >= 0).toList();

    return SizedBox(
      width: 272,
      height: 256,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Volumetric glow halo behind 3D emblem
          Transform.scale(
            scale: 0.75 + 0.25 * _crestScale.value,
            child: Container(
              width: 176,
              height: 176,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: isDark ? 0.38 : 0.20),
                    AppColors.secondary.withValues(alpha: isDark ? 0.20 : 0.12),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),

          // Outer 3D gyroscope orbital ring A
          _build3dOrbitalRing(
            isDark: isDark,
            rx: 1.08,
            ry: -0.35 + math.sin(phase) * 0.10,
            rz: phase * 0.5,
            scale: 0.5 + 0.5 * orbitScale,
            size: 224,
            primary: AppColors.primary,
            secondary: AppColors.secondary,
          ),

          // Inner counter-rotating 3D gyroscope orbital ring B
          _build3dOrbitalRing(
            isDark: isDark,
            rx: 1.12,
            ry: 0.42 + math.cos(phase) * 0.10,
            rz: -phase * 0.5,
            scale: 0.5 + 0.5 * orbitScale,
            size: 196,
            primary: AppColors.secondary,
            secondary: AppColors.accent,
          ),

          // Orbiting category tokens passing BEHIND the 3D prism
          for (final item in backTokens)
            _buildOrbitalBadge(item, isDark: isDark, orbitScale: orbitScale),

          // Center 3D extruded KeepRemind Glass Prism Emblem
          Transform.translate(
            offset: Offset(0, hoverY),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0020)
                ..rotateY(_crestTiltY.value + ambientTiltY)
                ..rotateX(_crestTiltX.value + ambientTiltX),
              child: Transform.scale(
                scale: _crestScale.value.clamp(0.0, 1.12),
                child: _build3dPrismCrest(isDark: isDark),
              ),
            ),
          ),

          // Orbiting category tokens passing IN FRONT OF the 3D prism
          for (final item in frontTokens)
            _buildOrbitalBadge(item, isDark: isDark, orbitScale: orbitScale),
        ],
      ),
    );
  }

  Widget _build3dOrbitalRing({
    required bool isDark,
    required double rx,
    required double ry,
    required double rz,
    required double scale,
    required double size,
    required Color primary,
    required Color secondary,
  }) {
    return Opacity(
      opacity: (_orbitAppear.value * 0.85).clamp(0.0, 1.0),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0018)
          ..rotateX(rx)
          ..rotateY(ry)
          ..rotateZ(rz),
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: primary.withValues(alpha: isDark ? 0.42 : 0.28),
                width: 1.6,
              ),
              gradient: SweepGradient(
                colors: [
                  primary.withValues(alpha: 0.0),
                  primary.withValues(alpha: isDark ? 0.22 : 0.14),
                  secondary.withValues(alpha: isDark ? 0.30 : 0.18),
                  secondary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrbitalBadge(
    _EvaluatedToken item, {
    required bool isDark,
    required double orbitScale,
  }) {
    // Smooth depth cueing: larger & sharper in front (+1), smaller & softer in back (-1)
    final normalizedDepth = (item.depth + 1.0) * 0.5; // 0..1
    final badgeScale = (0.72 + 0.34 * normalizedDepth) * orbitScale;
    final badgeOpacity = (0.45 + 0.55 * normalizedDepth) * orbitScale;

    return Transform.translate(
      offset: Offset(item.x, item.y),
      child: Opacity(
        opacity: badgeOpacity.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: badgeScale,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                    : [Colors.white, const Color(0xFFF1F5F9)],
              ),
              border: Border.all(
                color: item.token.color.withValues(alpha: isDark ? 0.65 : 0.45),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: item.token.color.withValues(alpha: isDark ? 0.35 : 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              item.token.icon,
              size: 19,
              color: item.token.color,
            ),
          ),
        ),
      ),
    );
  }

  Widget _build3dPrismCrest({required bool isDark}) {
    const double crestSize = 114;

    return SizedBox(
      width: crestSize + 10,
      height: crestSize + 14,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 3D Extrusion back bevel layer (creates physical thickness/depth)
          Transform.translate(
            offset: const Offset(4, 7),
            child: Container(
              width: crestSize,
              height: crestSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryDark.withValues(alpha: isDark ? 0.85 : 0.32),
                    AppColors.secondary.withValues(alpha: isDark ? 0.70 : 0.28),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary
                        .withValues(alpha: isDark ? 0.45 : 0.24),
                    blurRadius: 28,
                    spreadRadius: 2,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
            ),
          ),

          // Primary 3D frosted squircle crest face
          ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Container(
              width: crestSize,
              height: crestSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const [
                          Color(0xFF1E293B),
                          Color(0xFF14213D),
                          Color(0xFF0F2937),
                        ]
                      : const [
                          Color(0xFFFFFFFF),
                          Color(0xFFF0F7FF),
                          Color(0xFFE0F7F5),
                        ],
                ),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.20)
                      : Colors.white.withValues(alpha: 0.95),
                  width: 2.0,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Custom vector K + animated Amber checkmark + spark rays + cyan wave
                  CustomPaint(
                    painter: _BrandCrestPainter(
                      isDark: isDark,
                      checkProgress: _checkProgress.value,
                      raysProgress: _raysProgress.value,
                    ),
                  ),

                  // Diagonal 3D glass specular sheen sweep across the crest
                  if (_sheenProgress.value > 0 && _sheenProgress.value < 1)
                    Transform.translate(
                      offset: Offset(
                        (_sheenProgress.value * 2.4 - 1.2) * crestSize,
                        0,
                      ),
                      child: Transform.rotate(
                        angle: -0.45,
                        child: Container(
                          width: 34,
                          height: crestSize * 1.6,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.0),
                                Colors.white
                                    .withValues(alpha: isDark ? 0.22 : 0.60),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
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

  Widget _buildWordmark({required bool isDark}) {
    return Opacity(
      opacity: _wordmarkOpacity.value.clamp(0.0, 1.0),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0015)
          ..translateByDouble(0.0, _wordmarkSlide.value, 0.0, 1.0)
          ..rotateX((1.0 - _wordmarkOpacity.value) * 0.35),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Keep',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: isDark
                            ? const Color(0xFF60A5FA)
                            : AppColors.primary,
                      ),
                    ),
                    TextSpan(
                      text: 'Remind',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: isDark
                            ? const Color(0xFF2DD4BF)
                            : AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2),
              Transform.scale(
                scale: _raysProgress.value.clamp(0.0, 1.15),
                child: const SizedBox(
                  width: 18,
                  height: 18,
                  child: CustomPaint(
                    painter: _SparkRaysPainter(color: AppColors.accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomIndicator({required bool isDark}) {
    final progress = _introController.value.clamp(0.0, 1.0);
    return Opacity(
      opacity: _taglineOpacity.value,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              _MiniModuleDot(color: AppColors.lifePocketColor),
              SizedBox(width: 8),
              _MiniModuleDot(color: AppColors.freshCheckColor),
              SizedBox(width: 8),
              _MiniModuleDot(color: AppColors.docAlertColor),
              SizedBox(width: 8),
              _MiniModuleDot(color: AppColors.medicineCareColor),
              SizedBox(width: 8),
              _MiniModuleDot(color: AppColors.vaultColor),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: 120,
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : AppColors.primary.withValues(alpha: 0.12),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: math.max(0.12, progress),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.primary,
                      AppColors.secondary,
                      AppColors.accent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniModuleDot extends StatelessWidget {
  const _MiniModuleDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class _OrbitalTokenData {
  final IconData icon;
  final Color color;
  final double baseAngle;
  final double radiusX;
  final double radiusY;
  final double tiltZ;

  const _OrbitalTokenData({
    required this.icon,
    required this.color,
    required this.baseAngle,
    required this.radiusX,
    required this.radiusY,
    required this.tiltZ,
  });
}

class _EvaluatedToken {
  final _OrbitalTokenData token;
  final double x;
  final double y;
  final double depth;

  const _EvaluatedToken({
    required this.token,
    required this.x,
    required this.y,
    required this.depth,
  });
}

/// Paints the atmospheric 3D radial studio backdrop, bottom cyan wave,
/// subtle 3D horizon grid, and drifting depth particles.
class _SplashBackdropPainter extends CustomPainter {
  final bool isDark;
  final double introProgress;
  final double orbitPhase;

  const _SplashBackdropPainter({
    required this.isDark,
    required this.introProgress,
    required this.orbitPhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Studio radial gradient backdrop
    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.25),
        radius: 1.15,
        colors: isDark
            ? const [Color(0xFF172554), Color(0xFF0F172A), Color(0xFF060B16)]
            : const [Color(0xFFFFFFFF), Color(0xFFEEF6FF), Color(0xFFE4F7F5)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Soft secondary aurora bloom near bottom-right
    final auroraPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          0.65 + math.sin(orbitPhase) * 0.12,
          0.55 + math.cos(orbitPhase) * 0.08,
        ),
        radius: 0.75,
        colors: [
          AppColors.secondary.withValues(alpha: isDark ? 0.16 : 0.12),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, auroraPaint);

    // 3. Soft flowing cyan wave at the bottom matching the KeepRemind app icon
    final wavePath = Path()
      ..moveTo(0, size.height * 0.86)
      ..quadraticBezierTo(
        size.width * 0.32,
        size.height * (0.81 + math.sin(orbitPhase) * 0.012),
        size.width * 0.65,
        size.height * 0.87,
      )
      ..quadraticBezierTo(
        size.width * 0.86,
        size.height * (0.91 - math.cos(orbitPhase) * 0.01),
        size.width,
        size.height * 0.83,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final wavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                AppColors.primary.withValues(alpha: 0.14),
                AppColors.secondary.withValues(alpha: 0.18),
              ]
            : [
                const Color(0xFFBAE6FD).withValues(alpha: 0.35),
                const Color(0xFF99F6E4).withValues(alpha: 0.42),
              ],
      ).createShader(rect);
    canvas.drawPath(wavePath, wavePaint);

    // 4. Drifting 3D depth particles
    final particleColors = [
      AppColors.primary,
      AppColors.secondary,
      AppColors.accent,
    ];
    for (int i = 0; i < 16; i++) {
      final seed = i * 1.37;
      final px = ((math.sin(seed * 3.1 + orbitPhase * 0.18) + 1) * 0.5) *
          size.width;
      final py = ((math.cos(seed * 2.3 + orbitPhase * 0.14) + 1) * 0.5) *
          size.height;
      final depthScale = 0.45 + 0.55 * ((math.sin(seed + orbitPhase) + 1) * 0.5);
      final radius = (1.6 + (i % 3) * 1.1) * depthScale;
      final pColor = particleColors[i % particleColors.length];
      final pPaint = Paint()
        ..color = pColor.withValues(
          alpha: (isDark ? 0.38 : 0.24) * depthScale * introProgress.clamp(0, 1),
        );
      canvas.drawCircle(Offset(px, py), radius, pPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.introProgress != introProgress ||
      oldDelegate.orbitPhase != orbitPhase;
}

/// Renders the signature KeepRemind 'K' + animated golden checkmark inside the 3D crest.
class _BrandCrestPainter extends CustomPainter {
  final bool isDark;
  final double checkProgress;
  final double raysProgress;

  const _BrandCrestPainter({
    required this.isDark,
    required this.checkProgress,
    required this.raysProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Subtle lower wave ribbon matching app icon base
    final wavePath = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.42, h * 0.69, w, h * 0.80)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wavePath,
      Paint()
        ..shader = LinearGradient(
          colors: isDark
              ? [
                  AppColors.secondary.withValues(alpha: 0.28),
                  AppColors.primary.withValues(alpha: 0.22),
                ]
              : [
                  const Color(0xFFBAE6FD).withValues(alpha: 0.55),
                  const Color(0xFF5EEAD4).withValues(alpha: 0.48),
                ],
        ).createShader(Offset.zero & size),
    );

    // 2. Royal-blue vertical stem & lower leg of stylized 'K'
    final kColor = isDark ? const Color(0xFF60A5FA) : AppColors.primary;
    final kPaint = Paint()
      ..color = kColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.115
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Vertical spine
    canvas.drawLine(
      Offset(w * 0.30, h * 0.27),
      Offset(w * 0.30, h * 0.73),
      kPaint,
    );

    // Lower diagonal leg
    canvas.drawLine(
      Offset(w * 0.47, h * 0.53),
      Offset(w * 0.69, h * 0.73),
      kPaint,
    );

    // 3. Animated Golden-Amber Checkmark forming the upper/inner hook of the 'K'
    if (checkProgress > 0) {
      final checkPath = Path()
        ..moveTo(w * 0.34, h * 0.48)
        ..lineTo(w * 0.46, h * 0.59)
        ..lineTo(w * 0.73, h * 0.30);

      final checkPaint = Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      for (final metric in checkPath.computeMetrics()) {
        final extracted = metric.extractPath(
          0,
          metric.length * checkProgress.clamp(0.0, 1.0),
        );
        canvas.drawPath(extracted, checkPaint);
      }
    }

    // 4. Three radiating amber spark rays near top-right corner
    if (raysProgress > 0) {
      final scale = raysProgress.clamp(0.0, 1.0);
      final rayPaint = Paint()
        ..color = AppColors.accent.withValues(alpha: scale)
        ..strokeWidth = w * 0.042
        ..strokeCap = StrokeCap.round;

      final origin = Offset(w * 0.76, h * 0.23);
      final rays = [
        (angle: -1.65, len: w * 0.095),
        (angle: -1.05, len: w * 0.115),
        (angle: -0.45, len: w * 0.095),
      ];
      for (final ray in rays) {
        final startDist = w * 0.03;
        final endDist = startDist + ray.len * scale;
        canvas.drawLine(
          Offset(
            origin.dx + math.cos(ray.angle) * startDist,
            origin.dy + math.sin(ray.angle) * startDist,
          ),
          Offset(
            origin.dx + math.cos(ray.angle) * endDist,
            origin.dy + math.sin(ray.angle) * endDist,
          ),
          rayPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BrandCrestPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.checkProgress != checkProgress ||
      oldDelegate.raysProgress != raysProgress;
}

class _SparkRaysPainter extends CustomPainter {
  final Color color;
  const _SparkRaysPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final origin = Offset(2, size.height - 2);
    final angles = [-1.45, -0.95, -0.45];
    for (int i = 0; i < angles.length; i++) {
      final len = i == 1 ? 8.5 : 7.0;
      canvas.drawLine(
        Offset(
          origin.dx + math.cos(angles[i]) * 2.5,
          origin.dy + math.sin(angles[i]) * 2.5,
        ),
        Offset(
          origin.dx + math.cos(angles[i]) * (2.5 + len),
          origin.dy + math.sin(angles[i]) * (2.5 + len),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparkRaysPainter oldDelegate) =>
      oldDelegate.color != color;
}
