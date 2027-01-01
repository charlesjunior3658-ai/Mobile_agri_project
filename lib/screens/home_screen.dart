import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/repository_provider.dart';
import 'crop_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Crop> _crops = [];
  FarmSummary? _summary;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final crops = await repository.getCrops();
      final summary = await repository.getSummary();

      if (!mounted) return;

      setState(() {
        _crops = crops;
        _summary = summary;
        _loading = false;
        _error = null;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  // Open the form to add a new crop.
  Future<void> _addCrop() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CropFormScreen()),
    );

    if (result == true) {
      _load();
    }
  }

  // Open the form to edit an existing crop.
  Future<void> _editCrop(Crop crop) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CropFormScreen(crop: crop)),
    );

    if (result == true) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;

    return Scaffold(
      appBar: AppBar(title: const Text('AgriCarnet Market')),

      body: _body(summary),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCrop,
        icon: const Icon(Icons.add),
        label: const Text('Add Crop'),
      ),
    );
  }

  Widget _body(FarmSummary? summary) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || summary == null) {
      return Center(child: Text(_error ?? 'No data'));
    }

    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary card
        _SummaryCard(summary: summary),

        const SizedBox(height: 16),

        // Crops section
        Text('My crops', style: textTheme.titleLarge),

        const SizedBox(height: 8),

        if (_crops.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No crops added yet. Tap Add Crop to begin.'),
            ),
          ),

        // Display all crops with edit buttons.
        for (final crop in _crops)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.eco)),

              title: Text(crop.name),

              subtitle: Text('${crop.fieldName} - ${crop.status.label}'),

              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${summary.profitByCropId[crop.id] ?? 0} XAF'),

                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Edit crop',
                    onPressed: () => _editCrop(crop),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// Summary card
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final FarmSummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat('Expenses', '${summary.expensesXaf} XAF'),
            _Stat('Sales', '${summary.salesXaf} XAF'),
            _Stat('Profit', '${summary.profitXaf} XAF'),
          ],
        ),
      ),
    );
  }
}

// Individual summary statistic
class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
