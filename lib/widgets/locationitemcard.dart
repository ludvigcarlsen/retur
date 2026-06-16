import 'package:flutter/material.dart';
import 'package:retur/models/searchresponse.dart';
import 'package:retur/widgets/location_glyph.dart';

class LocationCard extends StatelessWidget {
  final Feature feature;
  final VoidCallback onTap;

  LocationCard({required this.feature, required this.onTap});

  @override
  Widget build(BuildContext context) {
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
                          const SizedBox(height: 8),
                          feature.properties.county != null
                              ? Text(
                                  feature.properties.county!,
                                  style: TextStyle(
                                      color: Colors.grey[600], fontSize: 12.0),
                                )
                              : Container(),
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
            const Divider(thickness: 1)
          ],
        ),
      ),
    );
  }
}
