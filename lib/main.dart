import 'package:flutter/services.dart';
import 'package:rebs_hrms/app.dart';
import 'package:rebs_hrms/core/helper/app_binding.dart';
import 'package:rebs_hrms/core/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(RebsApp(services: await AppServices.start()));
}
