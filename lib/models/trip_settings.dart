class TripSettings {
  bool includeFirstWalk;

  TripSettings(this.includeFirstWalk);

  TripSettings.def() : includeFirstWalk = true;

  Map<String, dynamic> toJson() {
    return {'includeFirstWalk': includeFirstWalk};
  }

  bool equals(TripSettings other) {
    return includeFirstWalk == other.includeFirstWalk;
  }

  factory TripSettings.fromJson(Map<String, dynamic> json) {
    return TripSettings(json['includeFirstWalk'] ?? true);
  }

  factory TripSettings.from(TripSettings settings) {
    return TripSettings(settings.includeFirstWalk);
  }
}
