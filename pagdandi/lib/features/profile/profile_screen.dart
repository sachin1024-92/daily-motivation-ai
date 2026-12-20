import 'package:flutter/material.dart';

/// The You tab: the user's profile, outings and saved routes.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('ProfileScreen')),
    );
  }
}
