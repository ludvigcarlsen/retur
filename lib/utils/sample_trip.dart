import 'package:retur/models/tripresponse.dart';

Leg sampleLeg(String mode, String code, [String? dest]) =>
    Leg(mode, null, null, Line(null, code, null), frontText: dest);

TripPattern sampleTripPattern(List<Leg> legs,
    {int startInMin = 4, int durationMin = 21}) {
  final start = DateTime.now().add(Duration(minutes: startInMin));
  final end = start.add(Duration(minutes: durationMin));
  final startIso = start.toIso8601String();
  final endIso = end.toIso8601String();
  return TripPattern(
      startIso, durationMin * 60, legs, null, endIso, endIso, startIso);
}
