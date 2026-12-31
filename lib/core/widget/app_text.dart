import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_colors.dart';
import 'package:rebs_hrms/core/theme/app_theme.dart';

class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    this.size = 14,
    this.weight = FontWeight.w500,
    this.color = AppColors.text,
    this.align,
    this.maxLines,
    this.height,
  });

  const AppText.muted(
    this.text, {
    super.key,
    this.size = 12,
    this.weight = FontWeight.w500,
    this.color = AppColors.textMuted,
    this.align,
    this.maxLines,
    this.height,
  });

  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final TextAlign? align;
  final int? maxLines;
  final double? height;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: AppTheme.style(
      size: size,
      weight: weight,
      color: color,
      height: height,
    ),
  );
}
