class Address {
  final String id;
  final String? userId; // Prisma uses userId (optional relation)
  final String? label;
  final String addressLine;
  final String? area;
  final String city;
  final String state;
  final double latitude;
  final double longitude;
  final String? instructions;

  Address({
    required this.id,
    this.userId,
    this.label,
    required this.addressLine,
    this.area,
    required this.city,
    required this.state,
    required this.latitude,
    required this.longitude,
    this.instructions,
  });

  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: json['id'] as String,
      userId: json['userId'] as String?,
      label: json['label'] as String?,
      addressLine: json['addressLine'] as String,
      area: json['area'] as String?,
      city: json['city'] as String,
      state: json['state'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      instructions: json['instructions'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'label': label,
      'addressLine': addressLine,
      'area': area,
      'city': city,
      'state': state,
      'latitude': latitude,
      'longitude': longitude,
      'instructions': instructions,
    };
  }
}
