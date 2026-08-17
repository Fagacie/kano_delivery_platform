class Address {
  final String id;
  final String customerId;
  final String label;
  final String formattedAddress;
  final double latitude;
  final double longitude;
  final bool isDefault;

  Address({
    required this.id,
    required this.customerId,
    required this.label,
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    this.isDefault = false,
  });

  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: json['id'] as String,
      customerId: json['customerId'] as String,
      label: json['label'] as String,
      formattedAddress: json['formattedAddress'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'label': label,
      'formattedAddress': formattedAddress,
      'latitude': latitude,
      'longitude': longitude,
      'isDefault': isDefault,
    };
  }
}
