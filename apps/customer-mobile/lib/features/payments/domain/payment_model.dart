class PaymentModel {
  final String id;
  final String deliveryId;
  final String customerId;
  final String amount;
  final String currency;
  final String status;
  final String reference;
  final DateTime initializedAt;

  PaymentModel({
    required this.id,
    required this.deliveryId,
    required this.customerId,
    required this.amount,
    required this.currency,
    required this.status,
    required this.reference,
    required this.initializedAt,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'] ?? '',
      deliveryId: json['deliveryId'] ?? '',
      customerId: json['customerId'] ?? '',
      amount: json['amount']?.toString() ?? '0',
      currency: json['currency'] ?? 'NGN',
      status: json['status'] ?? 'PENDING',
      reference: json['reference'] ?? '',
      initializedAt: json['initializedAt'] != null 
          ? DateTime.parse(json['initializedAt'])
          : DateTime.now(),
    );
  }
}
