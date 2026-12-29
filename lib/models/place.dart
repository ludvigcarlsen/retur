import 'package:retur/models/journey.dart' show StopPlace;

enum PlaceKind {
  home,
  work;

  String get label => this == PlaceKind.home ? 'Home' : 'Work';

  String get glyph =>
      this == PlaceKind.home ? 'assets/house.svg' : 'assets/briefcase.svg';
}

class Place {
  final String id;
  final String? label;
  final StopPlace stop;

  Place({required this.id, this.label, required this.stop});

  String get displayName => label ?? stop.name;

  Map<String, dynamic> toJson() =>
      {'id': id, 'label': label, 'stop': stop.toJson()};

  factory Place.fromJson(Map<String, dynamic> json) => Place(
        id: json['id'] as String,
        label: json['label'] as String?,
        stop: StopPlace.fromJson(json['stop'] as Map<String, dynamic>),
      );
}
