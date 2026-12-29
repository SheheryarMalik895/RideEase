class WalletModel {
  final String id;
  final String userId;
  final double balance;
  final List<TransactionModel> transactions;

  WalletModel({
    required this.id,
    required this.userId,
    required this.balance,
    required this.transactions,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      balance: (json['balance'] as num).toDouble(),
      transactions: (json['transactions'] as List<dynamic>?)
              ?.map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'balance': balance,
      'transactions': transactions.map((e) => e.toJson()).toList(),
    };
  }
}

class TransactionModel {
  final String id;
  final double amount;
  final String type;
  final DateTime timestamp;
  final String description;

  TransactionModel({
    required this.id,
    required this.amount,
    required this.type,
    required this.timestamp,
    required this.description,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      description: json['description'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'type': type,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
    };
  }
}
