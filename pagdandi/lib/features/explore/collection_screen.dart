import 'package:flutter/material.dart';

/// A curated collection of routes.
class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key, required this.collectionId});

  final String collectionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('CollectionScreen $collectionId')),
    );
  }
}
