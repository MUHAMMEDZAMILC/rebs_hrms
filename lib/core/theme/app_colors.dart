import 'package:rebs_hrms/core/material.dart';

class AppColors {
  AppColors._();

  static const Color page = Color(0xFFF7F8FD);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFEAEAF2);

  static const Color primary = Color(0xFF395FF2);
  static const Color primaryDeep = Color(0xFF2A48D0);
  static const Color navy = Color(0xFF19253F);

  static const Color text = Color(0xFF141C30);
  static const Color textMuted = Color(0xFF656D85);
  static const Color onDarkMuted = Color(0xFFB4C1E4);

  static const Color iconTile = Color(0xFFF1F3FF);
  static const Color infoBg = Color(0xFFEDF3FF);
  static const Color pillLight = Color(0xFFE6F3FF);

  static const Color pending = Color(0xFF9A5B00);
  static const Color pendingBg = Color(0xFFFFF4DE);
  static const Color success = Color(0xFF0B7A4B);
  static const Color successBg = Color(0xFFE4F7EE);
  static const Color danger = Color(0xFFC22F3D);
  static const Color dangerBg = Color(0xFFFDECEE);

  static const Color gaugeTrack = Color(0xFF364F85);
  static const List<Color> gauge = [
    Color(0xFF4761FC),
    Color(0xFF7797FE),
    Color(0xFF95C3FF),
  ];

  static const LinearGradient hero = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [Color(0xFF111D37), Color(0xFF182849), Color(0xFF1E3265)],
  );
  static const LinearGradient tile = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F3983), Color(0xFF2D4BAD), Color(0xFF355ACC)],
  );
  static const LinearGradient action = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF4A6DF6), primaryDeep],
  );
}
