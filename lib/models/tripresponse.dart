class TripResponse {
  final Data data;

  TripResponse(this.data);

  // Tolerates an error payload (`data: null`) or a non-200 body: a missing
  // branch collapses to an empty trip rather than throwing, so callers render
  // "no departures" instead of a raw exception string.
  factory TripResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return TripResponse(
        data is Map<String, dynamic> ? Data.fromJson(data) : Data(Trip(const [])));
  }
}

class Data {
  Trip trip;

  Data(this.trip);

  factory Data.fromJson(Map<String, dynamic> json) {
    final trip = json['trip'];
    return Data(trip is Map<String, dynamic> ? Trip.fromJson(trip) : Trip(const []));
  }
}

class Trip {
  List<TripPattern> tripPatterns;

  Trip(this.tripPatterns);

  factory Trip.fromJson(Map<String, dynamic> json) {
    final patterns = json['tripPatterns'];
    if (patterns is! List) return Trip(const []);
    return Trip(patterns
        .map((pattern) => TripPattern.fromJson(pattern as Map<String, dynamic>))
        .toList());
  }
}

class TripPattern {
  String expectedStartTime;
  int? duration;
  List<Leg> legs;
  double? distance;
  String expectedEndTime;
  String endTime;
  String startTime;

  TripPattern(this.expectedStartTime, this.duration, this.legs, this.distance,
      this.expectedEndTime, this.endTime, this.startTime);

  factory TripPattern.fromJson(Map<String, dynamic> json) {
    return TripPattern(
        json['expectedStartTime'],
        json['duration'],
        List<Leg>.from(json['legs'].map((leg) => Leg.fromJson(leg)).toList()),
        json['distance'],
        json['expectedEndTime'],
        json['endTime'],
        json['startTime']);
  }

  TripPattern? withoutAccessWalk() {
    if (legs.isEmpty || legs.first.mode != 'foot') return this;
    final rest = legs.sublist(1);
    if (rest.isEmpty) return null;
    final walkSeconds = legs.first.duration ?? 0;
    final boarding = DateTime.parse(startTime)
        .add(Duration(seconds: walkSeconds))
        .toIso8601String();
    return TripPattern(
        expectedStartTime,
        duration == null ? null : duration! - walkSeconds,
        rest,
        distance,
        expectedEndTime,
        endTime,
        boarding);
  }
}

class Leg {
  String mode;
  double? distance;
  int? duration;
  Line? line;
  String? frontText;

  Leg(this.mode, this.distance, this.duration, this.line, {this.frontText});

  factory Leg.fromJson(Map<String, dynamic> json) {
    return Leg(json['mode'], json['distance'], json['duration'],
        json['line'] != null ? Line.fromJson(json['line']) : null,
        frontText: json['fromEstimatedCall']?['destinationDisplay']
            ?['frontText'] as String?);
  }
}

class Line {
  String? id;
  String? publicCode;
  String? name;

  Line(this.id, this.publicCode, this.name);

  factory Line.fromJson(Map<String, dynamic> json) {
    return Line(json['id'], json['publicCode'], json['name']);
  }
}
