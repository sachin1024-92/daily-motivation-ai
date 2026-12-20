import 'package:flutter/material.dart';

/// Everything about one route.
class TourScreen extends StatelessWidget {
  const TourScreen({super.key, required this.tourId});

  final String tourId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('TourScreen $tourId')),
    );
  }
}
