import 'package:flutter/material.dart';

class PlaceholderWidget extends StatelessWidget {
  final String label;
  const PlaceholderWidget({super.key, this.label = 'Placeholder'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}
