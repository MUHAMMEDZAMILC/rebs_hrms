import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppDimensions {
  AppDimensions._();

  static const Size phoneDesign = Size(390, 844);

  /// Content column on tablets, so cards are not stretched edge to edge.
  static const double maxContentWidth = 640;
  static const double tabletBreakpoint = 600;

  static double get page => 20.w;
  static double get cardRadius => 20.r;
  static double get heroRadius => 32.r;
  static double get fieldRadius => 16.r;
}
