class PromoModel {
  final String id;
  final String code;
  final String description;
  final double discountPercentage;
  final DateTime expiryDate;
  final bool isActive;

  PromoModel({
    required this.id,
    required this.code,
    required this.description,
    required this.discountPercentage,
    required this.expiryDate,
    required this.isActive,
  });

  factory PromoModel.fromJson(Map<String, dynamic> json) {
    return PromoModel(
      id: json['id'] as String,
      code: json['code'] as String,
      description: json['description'] as String,
      discountPercentage: (json['discountPercentage'] as num).toDouble(),
      expiryDate: DateTime.parse(json['expiryDate'] as String),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'description': description,
      'discountPercentage': discountPercentage,
      'expiryDate': expiryDate.toIso8601String(),
      'isActive': isActive,
    };
  }
}
