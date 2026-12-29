import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/models/place.dart';
import 'package:retur/utils/location_categories.dart';
import 'package:retur/utils/transportmodes.dart';
import 'package:retur/widgets/leg_card.dart';

/// The location-type glyph used across search results, suggestions and My
/// places: a house for addresses, transport-mode badges for stops, a pin
/// otherwise. Driven by the Entur [category] (plus [id] for the NSR check).
class LocationGlyph extends StatelessWidget {
  const LocationGlyph(
      {super.key,
      required this.id,
      required this.category,
      this.size = 18,
      this.showTransport = true,
      this.kind});

  final String? id;
  final List<String> category;
  final double size;

  /// When false, stops fall back to the pin instead of transport-mode badges
  /// (My places shows only house/pin).
  final bool showTransport;

  final PlaceKind? kind;

  @override
  Widget build(BuildContext context) {
    if (kind != null) return _icon(kind!.glyph);

    final first = category.isEmpty ? null : category.first;

    if (first == LocationCategory.street.name ||
        first == LocationCategory.vegadresse.name) {
      return _icon('assets/house.svg');
    }

    final isStopPlace = (id?.contains("NSR") ?? false) &&
        first != LocationCategory.GroupOfStopPlaces.name;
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

  // uniform square footprint so house/pin sit consistently regardless of their
  // differing aspect ratios
  Widget _icon(String asset) => SizedBox(
        width: size,
        height: size,
        child: SvgPicture.asset(asset, fit: BoxFit.contain),
      );
}
