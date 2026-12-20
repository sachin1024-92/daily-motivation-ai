import 'package:flutter/material.dart';

/// A region and the routes in it.
class RegionScreen extends StatelessWidget {
  const RegionScreen({super.key, required this.regionId});

  final String regionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('RegionScreen $regionId')),
    );
  }
}
