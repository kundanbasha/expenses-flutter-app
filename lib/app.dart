import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'screens/app_shell.dart';
import 'theme/app_theme.dart';

class ExpensesApp extends StatelessWidget {
  const ExpensesApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) {
      return CupertinoApp(
        title: 'Expenses',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.cupertino(MediaQuery.platformBrightnessOf(context)),
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultCupertinoLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        home: const _CupertinoMaterialGlue(child: AppShell()),
      );
    }
    return MaterialApp(
      title: 'Expenses',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.materialLight(),
      darkTheme: AppTheme.materialDark(),
      themeMode: ThemeMode.system,
      home: const AppShell(),
    );
  }
}

/// Provide a [Material] ancestor so Material widgets (InkWell, Dismissible,
/// TextField, etc.) work inside a [CupertinoApp].
class _CupertinoMaterialGlue extends StatelessWidget {
  const _CupertinoMaterialGlue({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    return Theme(
      data: brightness == Brightness.dark
          ? AppTheme.materialDark()
          : AppTheme.materialLight(),
      child: Material(
        color: CupertinoTheme.of(context).scaffoldBackgroundColor,
        child: child,
      ),
    );
  }
}
