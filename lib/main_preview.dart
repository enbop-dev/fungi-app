import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:fungi_app/preview/sample_network.dart';
import 'package:fungi_app/preview/preview_workspace.dart';
import 'package:fungi_app/ui/pages/theme/app_theme.dart';

part 'preview/preview_lab.dart';

void main() => runApp(kIsWeb ? const PreviewLab() : const FungiPreview());

class FungiPreview extends StatelessWidget {
  const FungiPreview({
    super.key,
    this.scenario,
    this.unified = true,
    this.inlineDetails = false,
    this.themeMode = ThemeMode.system,
    this.exitFullScreen,
  });

  final Scenario? scenario;
  final bool unified, inlineDetails;
  final ThemeMode themeMode;
  final VoidCallback? exitFullScreen;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fungi Preview',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: themeMode,
    home: PreviewWorkspace(
      initialScenario: scenario,
      unified: unified,
      inlineDetails: inlineDetails,
      exitFullScreen: exitFullScreen,
    ),
  );
}
