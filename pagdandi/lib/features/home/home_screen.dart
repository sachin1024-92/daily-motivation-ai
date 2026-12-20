import 'package:flutter/material.dart';

/// The Home tab: the feed of outings from the user and the people they follow.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('HomeScreen')),
    );
  }
}
