class PointModel {
  final String id;
  final double latitude;
  final double longitude;
  final double altitude;
  final String name;
  final String category;
  final DateTime timestamp;
  final String? imagePath; // Tambahkan ini

  PointModel({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.name,
    required this.category,
    required this.timestamp,
    this.imagePath,
  });

  PointModel copyWith({
    String? name,
    String? category,
    String? imagePath,
  }) {
    return PointModel(
      id: this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      latitude: this.latitude,
      longitude: this.longitude,
      altitude: this.altitude,
      timestamp: this.timestamp,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  // Pastikan toMap dan fromMap juga diupdate agar tersimpan ke SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'name': name,
      'category': category,
      'timestamp': timestamp.toIso8601String(),
      'imagePath': imagePath, // Tambahkan ini
    };
  }

  factory PointModel.fromMap(Map<String, dynamic> map) {
    return PointModel(
      id: map['id'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      altitude: map['altitude'],
      name: map['name'],
      category: map['category'],
      timestamp: DateTime.parse(map['timestamp']),
      imagePath: map['imagePath'], // Tambahkan ini
    );
  }
}