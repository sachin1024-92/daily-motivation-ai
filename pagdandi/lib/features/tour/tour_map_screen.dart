import 'package:flutter/material.dart';

/// A route on a full-screen map.
class TourMapScreen extends StatelessWidget {
  const TourMapScreen({super.key, required this.tourId});

  final String tourId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('TourMapScreen $tourId')),
    );
  }
}
