import 'package:flutter/material.dart';
import 'package:retur/theme.dart';
import 'package:retur/widgets/shimmer.dart';

class TripCardSkeleton extends StatelessWidget {
  const TripCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 92,
      padding: const EdgeInsets.all(15.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.box),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Bone(80, 20, radius: AppRadius.pill),
          SizedBox(height: 10),
          Bone(double.infinity, 23, radius: AppRadius.pill),
        ],
      ),
    );
  }
}
