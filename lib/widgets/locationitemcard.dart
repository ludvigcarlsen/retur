import 'package:flutter/material.dart';
import 'package:retur/models/searchresponse.dart';
import 'package:retur/widgets/location_glyph.dart';

class LocationCard extends StatelessWidget {
  final Feature feature;
  final VoidCallback onTap;

  const LocationCard({super.key, required this.feature, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final county = feature.properties.county;
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.properties.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (county != null) ...[
                            const SizedBox(height: 5),
                            Text(
                              county,
                              style: TextStyle(
                                  color:
                                      scheme.onSurface.withValues(alpha: 0.6),
                                  fontSize: 12.0),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  LocationGlyph(
                      id: feature.properties.id,
                      category: feature.properties.category),
                ],
              ),
            ),
            Divider(
                thickness: 0.5,
                color: scheme.outlineVariant.withValues(alpha: 0.5))
          ],
        ),
      ),
    );
  }
}
