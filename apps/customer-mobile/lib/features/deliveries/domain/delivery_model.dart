class Delivery {
  final String id;
  final String customerId;
  final String status;
  final String pickupAddressId;
  final String dropoffAddressId;
  final double price;
  final DateTime createdAt;
  final DateTime updatedAt;

  Delivery({
    required this.id,
    required this.customerId,
    required this.status,
    required this.pickupAddressId,
    required this.dropoffAddressId,
    required this.price,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Delivery.fromJson(Map<String, dynamic> json) {
    return Delivery(
      id: json['id'] as String,
      customerId: json['customerId'] as String,
      status: json['status'] as String,
      pickupAddressId: json['pickupAddressId'] as String,
      dropoffAddressId: json['dropoffAddressId'] as String,
      price: (json['price'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'status': status,
      'pickupAddressId': pickupAddressId,
      'dropoffAddressId': dropoffAddressId,
      'price': price,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
