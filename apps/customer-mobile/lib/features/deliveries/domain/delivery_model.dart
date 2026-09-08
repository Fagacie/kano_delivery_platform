class Delivery {
  final String id;
  final String customerId;
  final String status;
  final String priority;
  final String packageDescription;
  final String? packageCategory;
  final String packageSize;
  final double? packageWeightKg;
  final double? packageValue;
  final bool fragile;
  final double? quotedAmount;
  final double? finalAmount;
  final String currency;
  final DateTime requestedAt;
  final DateTime? confirmedAt;
  final DateTime? assignedAt;
  final DateTime? arrivingAt;
  final DateTime? pickedUpAt;
  final DateTime? inTransitAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DeliveryAddress? pickupAddress;
  final DeliveryAddress? destinationAddress;
  final Map<String, dynamic>? rider;
  final String? riderId;

  Delivery({
    required this.id,
    required this.customerId,
    this.riderId,
    required this.status,
    required this.priority,
    required this.packageDescription,
    this.packageCategory,
    required this.packageSize,
    this.packageWeightKg,
    this.packageValue,
    this.fragile = false,
    this.quotedAmount,
    this.finalAmount,
    this.currency = 'NGN',
    required this.requestedAt,
    this.confirmedAt,
    this.assignedAt,
    this.arrivingAt,
    this.pickedUpAt,
    this.inTransitAt,
    this.deliveredAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    this.pickupAddress,
    this.destinationAddress,
    this.rider,
  });

  factory Delivery.fromJson(Map<String, dynamic> json) {
    return Delivery(
      id: json['id'] as String,
      customerId: json['customerId'] as String,
      riderId: json['riderId'] as String?,
      status: json['status'] as String,
      priority: json['priority'] as String? ?? 'STANDARD',
      packageDescription: json['packageDescription'] as String,
      packageCategory: json['packageCategory'] as String?,
      packageSize: json['packageSize'] as String,
      packageWeightKg: json['packageWeightKg'] != null
          ? (json['packageWeightKg'] as num).toDouble()
          : null,
      packageValue: json['packageValue'] != null
          ? (json['packageValue'] as num).toDouble()
          : null,
      fragile: json['fragile'] as bool? ?? false,
      quotedAmount: json['quotedAmount'] != null
          ? (json['quotedAmount'] as num).toDouble()
          : null,
      finalAmount: json['finalAmount'] != null
          ? (json['finalAmount'] as num).toDouble()
          : null,
      currency: json['currency'] as String? ?? 'NGN',
      requestedAt: DateTime.parse(json['requestedAt'] as String),
      confirmedAt: json['confirmedAt'] != null
          ? DateTime.parse(json['confirmedAt'] as String)
          : null,
      assignedAt: json['assignedAt'] != null
          ? DateTime.parse(json['assignedAt'] as String)
          : null,
      arrivingAt: json['arrivingAt'] != null
          ? DateTime.parse(json['arrivingAt'] as String)
          : null,
      pickedUpAt: json['pickedUpAt'] != null
          ? DateTime.parse(json['pickedUpAt'] as String)
          : null,
      inTransitAt: json['inTransitAt'] != null
          ? DateTime.parse(json['inTransitAt'] as String)
          : null,
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.parse(json['deliveredAt'] as String)
          : null,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.parse(json['cancelledAt'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      pickupAddress: json['pickupAddress'] != null
          ? DeliveryAddress.fromJson(
              json['pickupAddress'] as Map<String, dynamic>,
            )
          : null,
      destinationAddress: json['destinationAddress'] != null
          ? DeliveryAddress.fromJson(
              json['destinationAddress'] as Map<String, dynamic>,
            )
          : null,
      rider: json['rider'] as Map<String, dynamic>?,
    );
  }

  String get displayStatus {
    switch (status) {
      case 'DRAFT':
        return 'Draft';
      case 'QUOTED':
        return 'Quotation Ready';
      case 'CONFIRMED':
        return 'Payment Confirmed';
      case 'SEARCHING_RIDER':
        return 'Finding a Rider';
      case 'RIDER_ASSIGNED':
        return 'Rider Assigned';
      case 'RIDER_ARRIVING_PICKUP':
        return 'Rider Arriving';
      case 'PICKED_UP':
        return 'Package Picked Up';
      case 'IN_TRANSIT':
        return 'In Transit';
      case 'ARRIVING_DESTINATION':
        return 'Arriving at Destination';
      case 'DELIVERED':
        return 'Delivered';
      case 'CANCELLED':
        return 'Cancelled';
      case 'FAILED':
        return 'Failed';
      default:
        return status;
    }
  }

  bool get isActive =>
      status != 'DELIVERED' && status != 'CANCELLED' && status != 'FAILED';

  bool get isCancellable =>
      ['DRAFT', 'QUOTED', 'CONFIRMED', 'SEARCHING_RIDER']
          .contains(status);
}

class DeliveryAddress {
  final String addressLine;
  final String? area;
  final String city;
  final String state;
  final double? longitude;
  final double? latitude;

  DeliveryAddress({
    required this.addressLine,
    this.area,
    required this.city,
    required this.state,
    this.longitude,
    this.latitude,
  });

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) {
    return DeliveryAddress(
      addressLine: json['addressLine'] as String? ?? '',
      area: json['area'] as String?,
      city: json['city'] as String? ?? '',
      state: json['state'] as String? ?? '',
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
    );
  }

  String get shortDisplay => '$city, $state';
}
