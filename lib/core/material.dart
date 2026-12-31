/// The one place the app takes Material from. Flutter 3.47 moved Material to
/// the `material_ui` package, but GetX still uses the SDK's own types and the
/// two cannot be mixed. When GetX moves, only this line changes.
library;

// ignore: deprecated_member_use
export 'package:flutter/material.dart';
