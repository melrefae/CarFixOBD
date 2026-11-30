import 'package:flutter/material.dart';
import 'workshop_shell_screen.dart';

/// Main Workshop Entry Screen delegating to the 4-Tab [WorkshopShellScreen].
class HomeDashboardScreen extends StatelessWidget {
  final int initialTab;
  const HomeDashboardScreen({Key? key, this.initialTab = 0}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return WorkshopShellScreen(initialTab: initialTab);
  }
}
