// The only door between the screens and the data.
// Screens call this class and never talk to Supabase directly.
// Owner: Charles. Agreed by the whole team.

import '../models/models.dart';

abstract class FarmRepository {
  // Farmer: notebook
  Future<List<Crop>> getCrops();
  Future<Crop> addCrop(Crop crop); // returns the crop with its new id
  Future<void> updateCrop(Crop crop);

  Future<List<FarmTransaction>> getTransactions(String cropId);
  Future<void> addTransaction(FarmTransaction transaction);

  Future<FarmSummary> getSummary();

  // Marketplace
  Future<List<Listing>> getOpenListings();
  Future<void> publishListing(Listing listing);

  // Orders (the real back-end returns the orders of the logged-in user,
  // as buyer or as farmer)
  Future<List<OrderItem>> getOrders();
  Future<void> placeOrder(String listingId, int quantityKg);
  Future<void> acceptOrder(String orderId);
  Future<void> refuseOrder(String orderId);

  /// Simulated payment. The phone number 000000000 always fails,
  /// to show the error case in the demo. On success the order becomes
  /// paid, a sale is added to the farmer's notebook and the listing
  /// quantity goes down.
  Future<void> payOrder(String orderId, {String phone = ''});
}
