import 'package:flutter/material.dart';

/// Theme, units and other preferences.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('SettingsScreen')),
    );
  }
}
