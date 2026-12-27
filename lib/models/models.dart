// Data classes of AgriCarnet Market (version 2, with ids).
// Owner: Charles. Money is always an int in XAF, never a double.

enum CropStatus {
  planned('Planned'),
  growing('Growing'),
  readyToHarvest('Ready to harvest'),
  harvested('Harvested'),
  sold('Sold');

  const CropStatus(this.label);
  final String label;
}

enum TransactionType {
  expense('Expense'),
  sale('Sale');

  const TransactionType(this.label);
  final String label;
}

enum OrderStatus {
  pending('Pending'),
  accepted('Accepted'),
  refused('Refused'),
  paid('Paid'),
  delivered('Delivered');

  const OrderStatus(this.label);
  final String label;
}

/// Thrown by the repository when a rule is broken (bad quantity, payment
/// failure, unknown id...). Screens catch it and show [message].
class RepositoryException implements Exception {
  const RepositoryException(this.message);
  final String message;

  @override
  String toString() => message;
}

class Crop {
  const Crop({
    this.id = '',
    required this.name,
    required this.fieldName,
    required this.status,
    required this.plantingDate,
  });

  /// Empty id means "not saved yet": the repository gives the real id.
  final String id;
  final String name;
  final String fieldName;
  final CropStatus status;
  final DateTime plantingDate;

  Crop copyWith({
    String? id,
    String? name,
    String? fieldName,
    CropStatus? status,
    DateTime? plantingDate,
  }) {
    return Crop(
      id: id ?? this.id,
      name: name ?? this.name,
      fieldName: fieldName ?? this.fieldName,
      status: status ?? this.status,
      plantingDate: plantingDate ?? this.plantingDate,
    );
  }
}

class FarmTransaction {
  const FarmTransaction({
    this.id = '',
    required this.cropId,
    required this.type,
    required this.amountXaf,
    required this.category,
    required this.date,
    this.note = '',
    this.orderId,
  });

  final String id;
  final String cropId;
  final TransactionType type;
  final int amountXaf;
  final String category;
  final DateTime date;
  final String note;

  /// Set when the sale comes from a paid order.
  final String? orderId;

  FarmTransaction copyWith({String? id}) {
    return FarmTransaction(
      id: id ?? this.id,
      cropId: cropId,
      type: type,
      amountXaf: amountXaf,
      category: category,
      date: date,
      note: note,
      orderId: orderId,
    );
  }
}

class Listing {
  const Listing({
    this.id = '',
    required this.cropId,
    this.cropName = '',
    required this.farmerName,
    required this.village,
    required this.quantityKg,
    required this.priceXafPerKg,
    this.isOpen = true,
  });

  final String id;
  final String cropId;
  final String cropName;
  final String farmerName;
  final String village;
  final int quantityKg;
  final int priceXafPerKg;
  final bool isOpen;

  Listing copyWith({
    String? id,
    String? cropName,
    int? quantityKg,
    bool? isOpen,
  }) {
    return Listing(
      id: id ?? this.id,
      cropId: cropId,
      cropName: cropName ?? this.cropName,
      farmerName: farmerName,
      village: village,
      quantityKg: quantityKg ?? this.quantityKg,
      priceXafPerKg: priceXafPerKg,
      isOpen: isOpen ?? this.isOpen,
    );
  }
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.listingId,
    required this.cropName,
    required this.buyerName,
    required this.quantityKg,
    required this.totalXaf,
    required this.status,
  });

  final String id;
  final String listingId;
  final String cropName;
  final String buyerName;
  final int quantityKg;
  final int totalXaf;
  final OrderStatus status;

  OrderItem copyWith({OrderStatus? status}) {
    return OrderItem(
      id: id,
      listingId: listingId,
      cropName: cropName,
      buyerName: buyerName,
      quantityKg: quantityKg,
      totalXaf: totalXaf,
      status: status ?? this.status,
    );
  }
}

/// Totals shown on the farmer's home and summary screens.
class FarmSummary {
  const FarmSummary({
    required this.expensesXaf,
    required this.salesXaf,
    required this.profitByCropId,
  });

  final int expensesXaf;
  final int salesXaf;
  final Map<String, int> profitByCropId;

  int get profitXaf => salesXaf - expensesXaf;
}
