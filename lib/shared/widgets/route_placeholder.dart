import 'package:flutter/material.dart';

/// TEMPORARY page for a screen that is not implemented yet.
class RoutePlaceholder extends StatelessWidget {
  const RoutePlaceholder({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Text('Not implemented yet')),
    );
  }
}
