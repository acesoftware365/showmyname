import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/sign_config.dart';
import '../../../models/sign_mode.dart';

class EffectSign extends StatefulWidget {
  final SignConfig config;
  final bool preview;

  const EffectSign({
    super.key,
    required this.config,
    this.preview = false,
  });

  @override
  State<EffectSign> createState() => _EffectSignState();
}

class _EffectSignState extends State<EffectSign>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _fitFontSize({
    required BoxConstraints constraints,
    required String text,
    required double scale,
    required FontWeight weight,
    bool italic = false,
    bool led = false,
    bool marquee = false,
  }) {
    if (text.trim().isEmpty) return 40;
    final width = constraints.maxWidth * (led ? 0.88 : 0.90);
    final height = constraints.maxHeight * 0.84;
    final words = text.trim().split(RegExp(r'\s+')).join('\n');
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textAlign: TextAlign.center,
    );
    // Measure the longest unbroken word and the complete wrapped paragraph.
    // A single painter handles all words, including emoji and fallback fonts.
    bool fits(double size, {bool wordsOnly = false}) {
      final style = TextStyle(
        inherit: false,
        fontSize: size,
        fontWeight: weight,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        height: led ? 1.05 : 1.08,
        letterSpacing: led ? math.min(1.0, size / 24) : null,
      );
      painter.text =
          TextSpan(text: marquee && !wordsOnly ? text : words, style: style);
      painter.layout();
      if (painter.width > width - 1) return false;
      if (!marquee && !wordsOnly) {
        painter.text = TextSpan(text: text, style: style);
        painter.layout(maxWidth: width);
      }
      return wordsOnly
          ? painter.preferredLineHeight <= height
          : painter.height <= height;
    }

    double largest(double high, {bool wordsOnly = false}) {
      var low = 0.0;
      for (var i = 0; i < 16; i++) {
        final mid = (low + high) / 2;
        if (fits(mid, wordsOnly: wordsOnly)) {
          low = mid;
        } else {
          high = mid;
        }
      }
      return low;
    }

    try {
      final limit = largest(math.min(height, 230.0 * math.max(1.0, scale)));
      final requested = math.min(limit, 230.0) * scale.clamp(0.55, 5.0);
      // A scrolling phrase may exceed the viewport, but each word must fit.
      if (marquee && requested > limit) {
        return largest(math.min(requested, height), wordsOnly: true);
      }
      return math.min(requested, limit);
    } finally {
      painter.dispose();
    }
  }

  Widget _plainText(SignConfig c, double fontSize, {List<Shadow>? shadows}) {
    final text =
        c.showIcon ? '${c.iconSymbol} ${c.message ?? ''}' : c.message ?? '';
    final align =
        c.usageMode == SignUsageMode.concert ? TextAlign.center : c.textAlign;
    return Align(
      alignment: Alignment.center,
      child: FractionallySizedBox(
        widthFactor: 0.90,
        child: Center(
            heightFactor: 1,
            child: Text(
              text,
              textWidthBasis: TextWidthBasis.longestLine,
              textAlign: align,
              textScaler: TextScaler.noScaling,
              overflow: TextOverflow.visible,
              style: TextStyle(
                inherit: false,
                color: c.textColor,
                fontSize: fontSize,
                fontWeight: c.bold ? FontWeight.w800 : FontWeight.w400,
                fontStyle: c.italic ? FontStyle.italic : FontStyle.normal,
                decoration: c.underline
                    ? TextDecoration.underline
                    : TextDecoration.none,
                decorationColor: c.textColor,
                height: 1.08,
                shadows: shadows,
              ),
            )),
      ),
    );
  }

  Widget _neonText(SignConfig c, double fontSize) {
    final glow = c.neonGlowIntensity.clamp(0.0, 1.0);
    final glowColor = c.neonGlowColor;
    final shadows = [
      Shadow(color: glowColor.withOpacity(0.55 * glow), blurRadius: 10),
      Shadow(color: glowColor.withOpacity(0.45 * glow), blurRadius: 24),
      Shadow(color: glowColor.withOpacity(0.25 * glow), blurRadius: 42),
    ];

    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          c.message ?? '',
          textAlign: TextAlign.center,
          overflow: TextOverflow.visible,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            inherit: false,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = c.neonStrokeWidth.clamp(0.0, 6.0)
              ..color = glowColor.withOpacity(0.9),
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            height: 1.08,
            shadows: shadows,
          ),
        ),
        Text(
          c.message ?? '',
          textAlign: TextAlign.center,
          overflow: TextOverflow.visible,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            inherit: false,
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            height: 1.08,
            shadows: shadows,
          ),
        ),
      ],
    );
  }

  Widget _pulseText(SignConfig c, double fontSize) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final pulse = 0.75 + math.sin(_controller.value * math.pi * 2) * 0.25;
        return Transform.scale(
          scale: 0.98 + pulse * 0.04,
          child: Opacity(opacity: pulse.clamp(0.45, 1.0), child: child),
        );
      },
      child: _plainText(
        c,
        fontSize,
        shadows: [
          Shadow(color: c.textColor.withOpacity(0.8), blurRadius: 18),
          Shadow(color: c.textColor.withOpacity(0.35), blurRadius: 34),
        ],
      ),
    );
  }

  Widget _waveText(SignConfig c, double fontSize) {
    final message = c.message ?? '';
    if (message.trim().isEmpty) return const SizedBox.shrink();
    final amplitude = math.min(12.0, fontSize * 0.18);
    final style = TextStyle(
      inherit: false,
      color: c.textColor,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.08,
      shadows: [Shadow(color: c.textColor.withOpacity(0.45), blurRadius: 18)],
    );
    var index = 0;
    Widget letter(String char) {
      final phase = index++ * 0.55;
      return AnimatedBuilder(
        animation: _controller,
        child: Text(char, style: style, textScaler: TextScaler.noScaling),
        builder: (_, child) => Transform.translate(
          offset: Offset(
              0, math.sin(_controller.value * math.pi * 2 + phase) * amplitude),
          child: child,
        ),
      );
    }

    // Wrap whole words. Reserve both extremes of the wave and scale down
    // the complete group if separate glyphs are wider than the shaped text.
    return LayoutBuilder(builder: (context, bounds) {
      final width = bounds.maxWidth * 0.90;
      return Center(
          child: SizedBox(
        width: width,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: width,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final line in message.split('\n'))
                if (line.trim().isEmpty)
                  SizedBox(height: fontSize)
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: fontSize * 0.3,
                    children: [
                      for (final word in line.trim().split(RegExp(r'\s+')))
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: amplitude),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: word.characters.map(letter).toList()),
                          ),
                        ),
                    ],
                  ),
            ]),
          ),
        ),
      ));
    });
  }

  Widget _marqueeText(SignConfig c, double fontSize) {
    final message = (c.message ?? '').replaceAll(RegExp(r'[\r\n]+'), ' ');
    if (message.trim().isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final style = TextStyle(
          inherit: false,
          color: c.textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.0,
          shadows: [
            Shadow(color: c.textColor.withOpacity(0.55), blurRadius: 16),
          ],
        );
        final painter = TextPainter(
          text: TextSpan(text: message, style: style),
          maxLines: 1,
          textDirection: Directionality.of(context),
        )..layout();

        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final textWidth = painter.width;
        final textHeight = painter.height;
        painter.dispose();
        final gap = math.max(36.0, width * 0.20);
        final track = textWidth + gap;
        final speed = c.marqueeSpeed.clamp(20.0, 200.0);

        return ClipRect(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final elapsed = _controller.lastElapsedDuration ?? Duration.zero;
              final moved = (elapsed.inMicroseconds / 1e6 * speed) % track;
              final y = (height - textHeight) / 2;
              final leftToRight =
                  c.marqueeDirection == MotionDirection.leftToRight;
              final start = leftToRight ? -textWidth + moved : width - moved;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = -1; i < 5; i++)
                    Positioned(
                      left: leftToRight ? start - i * track : start + i * track,
                      top: y,
                      child: Text(
                        message,
                        textScaler: TextScaler.noScaling,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: style,
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _ledSign(SignConfig c, double fontSize) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final pulse = c.ledAnimation == LedAnimation.pulse
            ? 0.72 + math.sin(_controller.value * math.pi * 2) * 0.22
            : 1.0;

        return CustomPaint(
          painter: _LedMatrixPainter(
            direction: Directionality.of(context),
            message: c.message ?? '',
            color: c.ledColor,
            backgroundColor: c.backgroundColor,
            fontSize: fontSize,
            dotSize: c.ledDotSize,
            dotSpacing: c.ledDotSpacing,
            brightness: c.ledBrightness * pulse,
            glowIntensity: c.ledGlowIntensity,
            animation: c.ledAnimation,
            animationProgress: _controller.value,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }

  Widget _concertContent(SignConfig c, BoxConstraints constraints) {
    final fontSize = _fitFontSize(
      constraints: constraints,
      text: c.concertTextEffect == ConcertTextEffect.marquee
          ? (c.message ?? '').replaceAll(RegExp(r'[\r\n]+'), ' ')
          : c.message ?? '',
      scale: c.fontScale,
      weight: c.concertTextEffect == ConcertTextEffect.ledDotMatrix
          ? FontWeight.w900
          : FontWeight.w800,
      led: c.concertTextEffect == ConcertTextEffect.ledDotMatrix,
      marquee: c.concertTextEffect == ConcertTextEffect.marquee,
    );

    switch (c.concertTextEffect) {
      case ConcertTextEffect.ledDotMatrix:
        return _ledSign(c, fontSize);
      case ConcertTextEffect.neonGlow:
        return Center(
            child: FractionallySizedBox(
                widthFactor: 0.90, child: _neonText(c, fontSize)));
      case ConcertTextEffect.pulse:
        return _pulseText(c, fontSize);
      case ConcertTextEffect.marquee:
        return _marqueeText(c, fontSize);
      case ConcertTextEffect.wave:
        return Center(child: _waveText(c, fontSize * 0.85));
      case ConcertTextEffect.simple:
        return _plainText(c, fontSize);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.config;
    final insets = MediaQuery.maybeViewPaddingOf(context) ?? EdgeInsets.zero;
    return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: math.max(insets.left, insets.right),
          vertical: math.max(insets.top, insets.bottom),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (c.usageMode == SignUsageMode.concert) {
              return _concertContent(c, constraints);
            }

            final fontSize = _fitFontSize(
              constraints: constraints,
              text: c.showIcon
                  ? '${c.iconSymbol} ${c.message ?? ''}'
                  : c.message ?? '',
              scale: c.fontScale,
              weight: c.bold ? FontWeight.w800 : FontWeight.w400,
              italic: c.italic,
            );
            return _plainText(c, fontSize);
          },
        ));
  }
}

class _LedMatrixPainter extends CustomPainter {
  final TextDirection direction;
  final String message;
  final Color color;
  final Color backgroundColor;
  final double fontSize;
  final double dotSize;
  final double dotSpacing;
  final double brightness;
  final double glowIntensity;
  final LedAnimation animation;
  final double animationProgress;

  const _LedMatrixPainter({
    required this.direction,
    required this.message,
    required this.color,
    required this.backgroundColor,
    required this.fontSize,
    required this.dotSize,
    required this.dotSpacing,
    required this.brightness,
    required this.glowIntensity,
    required this.animation,
    required this.animationProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final panel = Offset.zero & size;
    canvas.drawRect(panel, Paint()..color = backgroundColor);
    canvas.save();
    canvas.clipRect(panel);
    final pitch = _effectivePitch;
    _drawBackgroundDots(canvas, size, pitch);
    final solid = fontSize < pitch * 5;

    final painter = TextPainter(
      text: TextSpan(
        text: message,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: math.min(1.0, fontSize / 24),
          height: 1.05,
          color: solid
              ? color.withValues(alpha: brightness.clamp(0.15, 1.0))
              : Colors.white,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: direction,
    )..layout(maxWidth: size.width * 0.88);

    var textOffset = Offset(
      (size.width - painter.width) / 2,
      (size.height - painter.height) / 2,
    );
    if (animation == LedAnimation.scrollLeft ||
        animation == LedAnimation.scrollRight) {
      final margin = pitch * 3;
      final start = animation == LedAnimation.scrollLeft
          ? size.width + margin
          : -painter.width - margin;
      final end = animation == LedAnimation.scrollLeft
          ? -painter.width - margin
          : size.width + margin;
      textOffset = Offset(
        start + (end - start) * animationProgress,
        (size.height - painter.height) / 2,
      );
    }

    // Small letters can disappear between LED dots. Paint them continuously.
    if (solid) {
      painter.paint(canvas, textOffset);
      painter.dispose();
      canvas.restore();
      return;
    }
    canvas.saveLayer(Offset.zero & size, Paint());
    painter.paint(canvas, textOffset);
    painter.dispose();
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..blendMode = BlendMode.srcIn,
    );
    _drawLitDots(canvas, size, pitch);
    canvas.restore();
    canvas.restore();
    canvas.restore();
  }

  double get _effectivePitch {
    final requested = dotSpacing.clamp(5.0, 14.0);
    final readable = (fontSize / 6.4).clamp(5.0, 11.0);
    return math.min(requested, readable);
  }

  void _drawBackgroundDots(Canvas canvas, Size size, double pitch) {
    final radius = (dotSize.clamp(2.0, 10.0) / 2).clamp(1.0, pitch / 3.0);
    final paint = Paint()..color = Colors.white.withOpacity(0.055);
    for (double y = pitch / 2; y < size.height; y += pitch) {
      for (double x = pitch / 2; x < size.width; x += pitch) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  void _drawLitDots(Canvas canvas, Size size, double pitch) {
    final radius = (dotSize.clamp(2.0, 10.0) / 2).clamp(1.0, pitch / 2.75);
    final b = brightness.clamp(0.15, 1.35);
    final lit = color.withOpacity((0.72 * b).clamp(0.15, 1.0));
    final hot = Color.lerp(Colors.white, color, 0.45)!
        .withOpacity((0.92 * b).clamp(0.2, 1.0));
    final glowPaint = Paint()
      ..color = color.withOpacity(0.22 * glowIntensity.clamp(0.0, 1.0) * b)
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        7 * glowIntensity.clamp(0.0, 1.0),
      );
    final dotPaint = Paint()..color = lit;
    final hotPaint = Paint()..color = hot;
    for (double y = pitch / 2; y < size.height; y += pitch) {
      for (double x = pitch / 2; x < size.width + pitch; x += pitch) {
        final p = Offset(x, y);
        canvas.drawCircle(p, radius * 1.65, glowPaint);
        canvas.drawCircle(p, radius, dotPaint);
        canvas.drawCircle(p.translate(-radius * 0.25, -radius * 0.25),
            radius * 0.38, hotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LedMatrixPainter oldDelegate) {
    return oldDelegate.direction != direction ||
        oldDelegate.message != message ||
        oldDelegate.color != color ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.fontSize != fontSize ||
        oldDelegate.dotSize != dotSize ||
        oldDelegate.dotSpacing != dotSpacing ||
        oldDelegate.brightness != brightness ||
        oldDelegate.glowIntensity != glowIntensity ||
        oldDelegate.animation != animation ||
        oldDelegate.animationProgress != animationProgress;
  }
}
