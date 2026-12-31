import 'dart:math' as math;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rebs_hrms/core/helper/fmt.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/widget/app_text.dart';

/// Half-circle gauge of time worked against a full day.
class DurationGauge extends StatelessWidget {
  const DurationGauge({super.key, required this.worked, required this.full});

  final Duration? worked;
  final Duration full;

  @override
  Widget build(BuildContext context) {
    final value = worked ?? Duration.zero;
    final ratio = full.inSeconds == 0 ? 0.0 : value.inSeconds / full.inSeconds;
    final label = worked == null ? '0h 00m' : Fmt.duration(value);
    final radius = 104.w;
    final stroke = 24.w;
    final height = radius + 30.w;
    return Semantics(
      label: '$label worked of ${full.inHours} hours',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0)),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, box) {
              final centre = Offset(box.maxWidth / 2, height - 4);
              final angle = math.pi * (1 + progress);
              final pill =
                  centre +
                  Offset(math.cos(angle), math.sin(angle)) * (radius + 32.w);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _GaugePainter(progress, radius, stroke, centre),
                    ),
                  ),
                  Positioned(
                    left: centre.dx - radius + stroke,
                    right: centre.dx - radius + stroke,
                    bottom: 0,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AppText(
                            label,
                            size: 34,
                            weight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                        AppText(
                          'of ${full.inHours}h workday',
                          size: 12,
                          color: AppColors.onDarkMuted,
                        ),
                      ],
                    ),
                  ),
                  if (worked != null)
                    Positioned(
                      left: pill.dx,
                      top: pill.dy,
                      child: FractionalTranslation(
                        translation: const Offset(-0.5, -0.5),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pillLight,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: AppText(
                            '${(ratio * 100).round()}%',
                            size: 11,
                            weight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter(this.progress, this.radius, this.stroke, this.centre);

  final double progress;
  final double radius;
  final double stroke;
  final Offset centre;

  @override
  void paint(Canvas canvas, Size size) {
    final arc = Rect.fromCircle(center: centre, radius: radius - stroke / 2);
    final band = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    canvas.drawArc(
      arc,
      math.pi,
      math.pi,
      false,
      band..color = AppColors.gaugeTrack,
    );

    final tick = Paint()
      ..color = const Color(0x40B4C1E4)
      ..strokeWidth = 1;
    for (var i = 0; i <= 16; i++) {
      final a = math.pi * (1 + i / 16);
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        centre + d * (radius + 5),
        centre + d * (radius + (i.isEven ? 11 : 8)),
        tick,
      );
    }

    if (progress <= 0) return;
    canvas.drawArc(
      arc,
      math.pi,
      math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..shader = const SweepGradient(
          startAngle: math.pi,
          endAngle: math.pi * 2,
          colors: AppColors.gauge,
        ).createShader(arc),
    );
    final end = math.pi * (1 + progress);
    final knob =
        centre + Offset(math.cos(end), math.sin(end)) * (radius - stroke / 2);
    canvas
      ..drawCircle(
        knob,
        stroke * 0.42,
        Paint()..color = const Color(0x4DFFFFFF),
      )
      ..drawCircle(knob, stroke * 0.22, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.progress != progress || old.radius != radius || old.centre != centre;
}
