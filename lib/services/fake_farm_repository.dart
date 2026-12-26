// In-memory data with the same rules as the future database.
// Lets everybody build screens before the back-end exists.

import '../models/models.dart';
import 'farm_repository.dart';

class FakeFarmRepository implements FarmRepository {
  int _nextId = 100;
  String _newId(String prefix) => '$prefix${_nextId++}';

  // Simulates the network, so that loading indicators can be tested.
  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 300));

  final List<Crop> _crops = [
    Crop(
      id: 'c1',
      name: 'Maize',
      fieldName: 'Field A',
      status: CropStatus.growing,
      plantingDate: DateTime(2026, 10, 5),
    ),
    Crop(
      id: 'c2',
      name: 'Cassava',
      fieldName: 'Field B',
      status: CropStatus.readyToHarvest,
      plantingDate: DateTime(2026, 3, 12),
    ),
    Crop(
      id: 'c3',
      name: 'Tomato',
      fieldName: 'Field C',
      status: CropStatus.growing,
      plantingDate: DateTime(2026, 11, 20),
    ),
  ];

  final List<FarmTransaction> _transactions = [
    FarmTransaction(
      id: 't1',
      cropId: 'c1',
      type: TransactionType.expense,
      amountXaf: 15000,
      category: 'Seeds',
      date: DateTime(2026, 10, 4),
    ),
    FarmTransaction(
      id: 't2',
      cropId: 'c1',
      type: TransactionType.expense,
      amountXaf: 20000,
      category: 'Labour',
      date: DateTime(2026, 10, 20),
    ),
    FarmTransaction(
      id: 't3',
      cropId: 'c2',
      type: TransactionType.expense,
      amountXaf: 25000,
      category: 'Labour',
      date: DateTime(2026, 4, 2),
    ),
    FarmTransaction(
      id: 't4',
      cropId: 'c2',
      type: TransactionType.sale,
      amountXaf: 80000,
      category: 'Market sale',
      date: DateTime(2026, 11, 28),
    ),
    FarmTransaction(
      id: 't5',
      cropId: 'c3',
      type: TransactionType.expense,
      amountXaf: 12000,
      category: 'Fertilizer',
      date: DateTime(2026, 12, 1),
    ),
  ];

  final List<Listing> _listings = [
    const Listing(
      id: 'l1',
      cropId: 'c2',
      cropName: 'Cassava',
      farmerName: 'Amina Ngo',
      village: 'Mbalmayo',
      quantityKg: 120,
      priceXafPerKg: 250,
    ),
    const Listing(
      id: 'l2',
      cropId: 'c3',
      cropName: 'Tomato',
      farmerName: 'Paul Essomba',
      village: 'Obala',
      quantityKg: 60,
      priceXafPerKg: 400,
    ),
    const Listing(
      id: 'l3',
      cropId: 'c1',
      cropName: 'Maize',
      farmerName: 'Grace Tabi',
      village: 'Bafia',
      quantityKg: 200,
      priceXafPerKg: 180,
    ),
  ];

  final List<OrderItem> _orders = [
    const OrderItem(
      id: 'o1',
      listingId: 'l1',
      cropName: 'Cassava',
      buyerName: 'Restaurant Mboa',
      quantityKg: 40,
      totalXaf: 10000,
      status: OrderStatus.pending,
    ),
  ];

  // ---------- helpers

  int _indexOfCrop(String id) {
    final i = _crops.indexWhere((c) => c.id == id);
    if (i < 0) throw const RepositoryException('Crop not found');
    return i;
  }

  int _indexOfListing(String id) {
    final i = _listings.indexWhere((l) => l.id == id);
    if (i < 0) throw const RepositoryException('Listing not found');
    return i;
  }

  int _indexOfOrder(String id) {
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) throw const RepositoryException('Order not found');
    return i;
  }

  // ---------- crops

  @override
  Future<List<Crop>> getCrops() async {
    await _delay();
    return List<Crop>.of(_crops);
  }

  @override
  Future<Crop> addCrop(Crop crop) async {
    await _delay();
    if (crop.name.trim().isEmpty) {
      throw const RepositoryException('A crop needs a name');
    }
    final saved = crop.copyWith(id: _newId('c'));
    _crops.add(saved);
    return saved;
  }

  @override
  Future<void> updateCrop(Crop crop) async {
    await _delay();
    _crops[_indexOfCrop(crop.id)] = crop;
  }

  // ---------- transactions

  @override
  Future<List<FarmTransaction>> getTransactions(String cropId) async {
    await _delay();
    return _transactions.where((t) => t.cropId == cropId).toList();
  }

  @override
  Future<void> addTransaction(FarmTransaction transaction) async {
    await _delay();
    _indexOfCrop(transaction.cropId); // checks that the crop exists
    if (transaction.amountXaf <= 0) {
      throw const RepositoryException('The amount must be above 0');
    }
    _transactions.add(transaction.copyWith(id: _newId('t')));
  }

  @override
  Future<FarmSummary> getSummary() async {
    await _delay();
    var expenses = 0;
    var sales = 0;
    final profitByCrop = <String, int>{};
    for (final t in _transactions) {
      final signed =
          t.type == TransactionType.sale ? t.amountXaf : -t.amountXaf;
      if (t.type == TransactionType.sale) {
        sales += t.amountXaf;
      } else {
        expenses += t.amountXaf;
      }
      profitByCrop[t.cropId] = (profitByCrop[t.cropId] ?? 0) + signed;
    }
    return FarmSummary(
      expensesXaf: expenses,
      salesXaf: sales,
      profitByCropId: profitByCrop,
    );
  }

  // ---------- marketplace

  @override
  Future<List<Listing>> getOpenListings() async {
    await _delay();
    return _listings.where((l) => l.isOpen && l.quantityKg > 0).toList();
  }

  @override
  Future<void> publishListing(Listing listing) async {
    await _delay();
    final crop = _crops[_indexOfCrop(listing.cropId)];
    if (listing.quantityKg < 1) {
      throw const RepositoryException('The quantity must be at least 1 kg');
    }
    if (listing.priceXafPerKg < 1) {
      throw const RepositoryException('The price must be above 0');
    }
    _listings.add(listing.copyWith(id: _newId('l'), cropName: crop.name));
  }

  // ---------- orders

  @override
  Future<List<OrderItem>> getOrders() async {
    await _delay();
    return List<OrderItem>.of(_orders);
  }

  @override
  Future<void> placeOrder(String listingId, int quantityKg) async {
    await _delay();
    final listing = _listings[_indexOfListing(listingId)];
    if (!listing.isOpen) {
      throw const RepositoryException('This listing is closed');
    }
    if (quantityKg < 1) {
      throw const RepositoryException('The quantity must be at least 1 kg');
    }
    if (quantityKg > listing.quantityKg) {
      throw RepositoryException(
        'Only ${listing.quantityKg} kg are available',
      );
    }
    _orders.add(
      OrderItem(
        id: _newId('o'),
        listingId: listing.id,
        cropName: listing.cropName,
        buyerName: 'Me (buyer)',
        quantityKg: quantityKg,
        totalXaf: quantityKg * listing.priceXafPerKg,
        status: OrderStatus.pending,
      ),
    );
  }

  @override
  Future<void> acceptOrder(String orderId) async {
    await _delay();
    final i = _indexOfOrder(orderId);
    if (_orders[i].status != OrderStatus.pending) {
      throw const RepositoryException('Only a pending order can be accepted');
    }
    _orders[i] = _orders[i].copyWith(status: OrderStatus.accepted);
  }

  @override
  Future<void> refuseOrder(String orderId) async {
    await _delay();
    final i = _indexOfOrder(orderId);
    if (_orders[i].status != OrderStatus.pending) {
      throw const RepositoryException('Only a pending order can be refused');
    }
    _orders[i] = _orders[i].copyWith(status: OrderStatus.refused);
  }

  @override
  Future<void> payOrder(String orderId, {String phone = ''}) async {
    await _delay();
    final i = _indexOfOrder(orderId);
    final order = _orders[i];
    if (order.status != OrderStatus.accepted) {
      throw const RepositoryException('Only an accepted order can be paid');
    }
    if (phone == '000000000') {
      throw const RepositoryException('Payment failed (simulation)');
    }

    // One logical step: the three changes below happen together.
    final listingIndex = _indexOfListing(order.listingId);
    final listing = _listings[listingIndex];
    if (order.quantityKg > listing.quantityKg) {
      throw const RepositoryException('Not enough stock any more');
    }
    final remaining = listing.quantityKg - order.quantityKg;

    _orders[i] = order.copyWith(status: OrderStatus.paid);
    _listings[listingIndex] = listing.copyWith(
      quantityKg: remaining,
      isOpen: remaining > 0,
    );
    _transactions.add(
      FarmTransaction(
        id: _newId('t'),
        cropId: listing.cropId,
        type: TransactionType.sale,
        amountXaf: order.totalXaf,
        category: 'Marketplace order',
        date: DateTime.now(),
        orderId: order.id,
      ),
    );
  }
}
