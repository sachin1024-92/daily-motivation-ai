import 'package:flutter/material.dart';

/// About the app, the demo data and the licences.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('AboutScreen')),
    );
  }
}
