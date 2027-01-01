import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/repository_provider.dart';

class CropFormScreen extends StatefulWidget {
  final Crop? crop;

  const CropFormScreen({super.key, this.crop});

  @override
  State<CropFormScreen> createState() => _CropFormScreenState();
}

class _CropFormScreenState extends State<CropFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _fieldController = TextEditingController();

  CropStatus _selectedStatus = CropStatus.planned;
  DateTime? _plantingDate;

  bool _isSaving = false;

  bool get _isEditing => widget.crop != null;

  @override
  void initState() {
    super.initState();

    // Fill the form when editing an existing crop.
    if (widget.crop != null) {
      _nameController.text = widget.crop!.name;
      _fieldController.text = widget.crop!.fieldName;
      _selectedStatus = widget.crop!.status;
      _plantingDate = widget.crop!.plantingDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fieldController.dispose();
    super.dispose();
  }

  Future<void> _selectPlantingDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _plantingDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null) {
      setState(() {
        _plantingDate = pickedDate;
      });
    }
  }

  Future<void> _saveCrop() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_plantingDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a planting date')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final crop = Crop(
        id: widget.crop?.id ?? '',
        name: _nameController.text.trim(),
        fieldName: _fieldController.text.trim(),
        status: _selectedStatus,
        plantingDate: _plantingDate!,
      );

      if (_isEditing) {
        await repository.updateCrop(crop);
      } else {
        await repository.addCrop(crop);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Crop updated successfully!'
                : 'Crop added successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving crop: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Crop' : 'Add a Crop')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Text(
                _isEditing ? 'Update crop details' : 'Add a new crop',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              // Crop name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Crop name',
                  hintText: 'Example: Tomatoes',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.eco),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the crop name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Field name
              TextFormField(
                controller: _fieldController,
                decoration: const InputDecoration(
                  labelText: 'Field name',
                  hintText: 'Example: Field A',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.landscape),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the field name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Crop status
              DropdownButtonFormField<CropStatus>(
                initialValue: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Crop status',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.info_outline),
                ),
                items: CropStatus.values.map((status) {
                  return DropdownMenuItem<CropStatus>(
                    value: status,
                    child: Text(status.label),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 16),

              // Planting date
              OutlinedButton.icon(
                onPressed: _selectPlantingDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  _plantingDate == null
                      ? 'Select planting date'
                      : 'Planted on: '
                            '${_plantingDate!.day}/'
                            '${_plantingDate!.month}/'
                            '${_plantingDate!.year}',
                ),
              ),

              const SizedBox(height: 30),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveCrop,
                  child: _isSaving
                      ? const CircularProgressIndicator()
                      : Text(_isEditing ? 'Update Crop' : 'Save Crop'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
