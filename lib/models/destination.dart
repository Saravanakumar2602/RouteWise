class Destination {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final bool isHome;
  final bool isVisited;

  const Destination({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.isHome = false,
    this.isVisited = false,
  });

  Destination copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    bool? isHome,
    bool? isVisited,
  }) {
    return Destination(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isHome: isHome ?? this.isHome,
      isVisited: isVisited ?? this.isVisited,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'isHome': isHome,
      'isVisited': isVisited,
    };
  }

  factory Destination.fromMap(Map<String, dynamic> map) {
    return Destination(
      id: map['id'] as String,
      name: map['name'] as String,
      latitude: map['latitude'] as double,
      longitude: map['longitude'] as double,
      isHome: map['isHome'] as bool? ?? false,
      isVisited: map['isVisited'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Destination &&
        other.id == id &&
        other.name == name &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.isHome == isHome &&
        other.isVisited == isVisited;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        latitude.hashCode ^
        longitude.hashCode ^
        isHome.hashCode ^
        isVisited.hashCode;
  }
}
