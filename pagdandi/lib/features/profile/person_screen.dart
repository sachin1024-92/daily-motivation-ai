import 'package:flutter/material.dart';

/// Someone else's profile.
class PersonScreen extends StatelessWidget {
  const PersonScreen({super.key, required this.personId});

  final String personId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('PersonScreen $personId')),
    );
  }
}
