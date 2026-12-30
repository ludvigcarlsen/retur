import 'package:flutter/material.dart';
import 'package:retur/utils/location_categories.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/widgets/leg_card.dart';
import 'package:retur/widgets/svg_icon.dart';

class LocationGlyph extends StatelessWidget {
  const LocationGlyph(
      {super.key,
      required this.id,
      required this.category,
      this.size = 18,
      this.showTransport = true});

  final String? id;
  final List<String> category;
  final double size;

  final bool showTransport;

  @override
  Widget build(BuildContext context) {
    final first = category.isEmpty ? null : category.first;

    if (first == LocationCategory.street.value ||
        first == LocationCategory.vegadresse.value) {
      return _icon('assets/house.svg');
    }

    final isStopPlace = (id?.contains("NSR") ?? false) &&
        first != LocationCategory.groupOfStopPlaces.value;
    if (showTransport && isStopPlace) {
      final badges = <Widget>[];
      for (final cat in category.toSet()) {
        final mode = toTransportMode[cat];
        if (mode == null) continue;
        if (badges.isNotEmpty) badges.add(const SizedBox(width: 4));
        badges.add(LegCard(
          padding: 3,
          color: TransportMode.transportColorMap[mode.name],
          child: LegCard.transportLeg(mode.name, null),
        ));
      }
      if (badges.isNotEmpty) {
        return Row(mainAxisSize: MainAxisSize.min, children: badges);
      }
    }

    return _icon('assets/pin.svg');
  }

  Widget _icon(String asset) => SvgIcon(asset, size: size);
}
