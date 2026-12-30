import 'package:retur/utils/transportmodes.dart';

enum LocationCategory {
  onstreetBus('onstreetBus'),
  metroStation('metroStation'),
  onstreetTram('onstreetTram'),
  railStation('railStation'),
  street('street'),
  vegadresse('vegadresse'),
  groupOfStopPlaces('GroupOfStopPlaces'),
  poi('poi'),
  ferryStop('ferryStop'),
  airport('airport'),
  busStation('busStation');

  const LocationCategory(this.value);

  final String value;
}

final Map<String, TransportMode> toTransportMode = {
  LocationCategory.onstreetBus.value: TransportMode.bus,
  LocationCategory.metroStation.value: TransportMode.metro,
  LocationCategory.onstreetTram.value: TransportMode.tram,
  LocationCategory.railStation.value: TransportMode.rail,
  LocationCategory.ferryStop.value: TransportMode.water,
  LocationCategory.airport.value: TransportMode.air,
  LocationCategory.busStation.value: TransportMode.bus
};
