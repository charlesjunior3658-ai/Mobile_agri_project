import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/repository_provider.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  List<Listing> _listings = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final listings = await repository.getOpenListings();
      if (!mounted) return;
      setState(() {
        _listings = listings;
        _loading = false;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Market')),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text(_error!));
    }
    if (_listings.isEmpty) {
      return const Center(child: Text('No listings yet'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _listings.length,
      itemBuilder: (context, index) {
        final l = _listings[index];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.storefront)),
            title: Text('${l.cropName} - ${l.quantityKg} kg'),
            subtitle: Text('${l.farmerName}, ${l.village}'),
            trailing: Text('${l.priceXafPerKg} XAF/kg'),
          ),
        );
      },
    );
  }
}
