import 'package:flutter/material.dart';

/// One completed outing.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('ActivityScreen $activityId')),
    );
  }
}
