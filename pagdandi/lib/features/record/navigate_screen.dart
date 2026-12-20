import 'package:flutter/material.dart';

/// Turn-by-turn navigation along a route (simulated).
class NavigateScreen extends StatelessWidget {
  const NavigateScreen({super.key, required this.tourId});

  final String tourId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('NavigateScreen $tourId')),
    );
  }
}
