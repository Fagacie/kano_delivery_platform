class RiderLocation {
  final String id;
  final String riderId;
  final String deliveryId;
  final double latitude;
  final double longitude;
  final double? accuracyM;
  final DateTime recordedAt;

  RiderLocation({
    required this.id,
    required this.riderId,
    required this.deliveryId,
    required this.latitude,
    required this.longitude,
    this.accuracyM,
    required this.recordedAt,
  });

  factory RiderLocation.fromJson(Map<String, dynamic> json) {
    return RiderLocation(
      id: json['id'] as String,
      riderId: json['riderId'] as String,
      deliveryId: json['deliveryId'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracyM: json['accuracyM'] != null
          ? (json['accuracyM'] as num).toDouble()
          : null,
      recordedAt: DateTime.parse(json['recordedAt'] as String),
    );
  }
}
