import 'dart:async';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rebs_hrms/core/constants/app_dimensions.dart';
import 'package:rebs_hrms/core/error/toast.dart';
import 'package:rebs_hrms/core/helper/app_binding.dart';
import 'package:rebs_hrms/core/helper/app_pages.dart';
import 'package:rebs_hrms/core/material.dart';
import 'package:rebs_hrms/core/theme/app_theme.dart';

class RebsApp extends StatelessWidget {
  const RebsApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final size = view.physicalSize / view.devicePixelRatio;
    final tablet = size.shortestSide >= AppDimensions.tabletBreakpoint;
    return ScreenUtilInit(
      // Tablets keep true sizes instead of scaling the phone design up.
      designSize: tablet ? size : AppDimensions.phoneDesign,
      minTextAdapt: true,
      builder: (context, _) => GetMaterialApp(
        title: 'REBS HRMS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        scaffoldMessengerKey: Toast.key,
        initialBinding: AppBinding(services),
        initialRoute: AppRoutes.shell,
        onDispose: () => unawaited(services.dispose()),
        getPages: AppPages.pages,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.3,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
