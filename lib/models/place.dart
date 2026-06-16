import 'package:retur/models/journey.dart' show StopPlace;

class Place {
  final String id;
  final String? label;
  final StopPlace stop;

  Place({required this.id, this.label, required this.stop});

  String get displayName => label ?? stop.name ?? '?';

  Map<String, dynamic> toJson() =>
      {'id': id, 'label': label, 'stop': stop.toJson()};

  factory Place.fromJson(Map<String, dynamic> json) => Place(
        id: json['id'] as String,
        label: json['label'] as String?,
        stop: StopPlace.fromJson(json['stop'] as Map<String, dynamic>),
      );
}
