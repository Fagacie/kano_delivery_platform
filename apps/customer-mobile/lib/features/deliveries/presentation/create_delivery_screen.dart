import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../addresses/domain/address_model.dart';
import '../providers/delivery_provider.dart';
import 'select_address_screen.dart';

class CreateDeliveryScreen extends ConsumerStatefulWidget {
  const CreateDeliveryScreen({super.key});

  @override
  ConsumerState<CreateDeliveryScreen> createState() =>
      _CreateDeliveryScreenState();
}

class _CreateDeliveryScreenState extends ConsumerState<CreateDeliveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _weightController = TextEditingController();
  final _valueController = TextEditingController();

  Address? _pickupAddress;
  Address? _destinationAddress;
  String _packageSize = 'SMALL';
  String _priority = 'STANDARD';
  bool _fragile = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    _categoryController.dispose();
    _weightController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  Future<void> _selectAddress({required bool isPickup}) async {
    final selected = await Navigator.of(context).push<Address>(
      MaterialPageRoute(
        builder: (context) => SelectAddressScreen(
          title: isPickup ? 'Select Pickup' : 'Select Destination',
        ),
      ),
    );
    if (selected != null) {
      setState(() {
        if (isPickup) {
          _pickupAddress = selected;
        } else {
          _destinationAddress = selected;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickupAddress == null || _destinationAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both pickup and destination addresses'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final delivery = await ref
          .read(deliveryListProvider.notifier)
          .createDelivery(
            pickupAddressId: _pickupAddress!.id,
            destinationAddressId: _destinationAddress!.id,
            packageDescription: _descriptionController.text.trim(),
            packageCategory: _categoryController.text.trim().isEmpty
                ? null
                : _categoryController.text.trim(),
            packageSize: _packageSize,
            packageWeightKg: _weightController.text.trim().isEmpty
                ? null
                : double.tryParse(_weightController.text.trim()),
            packageValue: _valueController.text.trim().isEmpty
                ? null
                : double.tryParse(_valueController.text.trim()),
            fragile: _fragile,
            priority: _priority,
          );

      if (mounted && delivery != null) {
        _showQuotationDialog(delivery.quotedAmount, delivery.currency);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showQuotationDialog(double? amount, String currency) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delivery Created!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 64),
            const SizedBox(height: 16),
            Text(
              amount != null
                  ? 'Quoted Price: $currency ${amount.toStringAsFixed(2)}'
                  : 'Quotation pending',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Your delivery request has been submitted.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // close dialog
              Navigator.of(this.context).pop(); // go back
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Delivery')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pickup Address
              Text(
                'Pickup Address',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _AddressTile(
                address: _pickupAddress,
                hint: 'Select pickup address',
                icon: Icons.location_on,
                onTap: () => _selectAddress(isPickup: true),
              ),
              const SizedBox(height: 20),

              // Destination Address
              Text(
                'Destination Address',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _AddressTile(
                address: _destinationAddress,
                hint: 'Select destination address',
                icon: Icons.flag,
                onTap: () => _selectAddress(isPickup: false),
              ),
              const SizedBox(height: 20),

              // Package Description
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Package Description *',
                  hintText: 'e.g. Documents, Electronics, Food',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
                enabled: !_isSubmitting,
              ),
              const SizedBox(height: 16),

              // Package Category
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Category (optional)',
                  hintText: 'e.g. Electronics, Food, Clothing',
                ),
                enabled: !_isSubmitting,
              ),
              const SizedBox(height: 16),

              // Package Size
              DropdownButtonFormField<String>(
                initialValue: _packageSize,
                decoration: const InputDecoration(labelText: 'Package Size'),
                items: const [
                  DropdownMenuItem(value: 'SMALL', child: Text('Small')),
                  DropdownMenuItem(value: 'MEDIUM', child: Text('Medium')),
                  DropdownMenuItem(value: 'LARGE', child: Text('Large')),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (v) => setState(() => _packageSize = v!),
              ),
              const SizedBox(height: 16),

              // Weight & Value
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _weightController,
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !_isSubmitting,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _valueController,
                      decoration: const InputDecoration(labelText: 'Value (₦)'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !_isSubmitting,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Priority
              DropdownButtonFormField<String>(
                initialValue: _priority,
                decoration: const InputDecoration(labelText: 'Priority'),
                items: const [
                  DropdownMenuItem(value: 'STANDARD', child: Text('Standard')),
                  DropdownMenuItem(
                    value: 'EXPRESS',
                    child: Text('Express (1.5x)'),
                  ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (v) => setState(() => _priority = v!),
              ),
              const SizedBox(height: 16),

              // Fragile
              SwitchListTile(
                title: const Text('Fragile Package'),
                subtitle: const Text('+₦200 surcharge'),
                value: _fragile,
                onChanged: _isSubmitting
                    ? null
                    : (v) => setState(() => _fragile = v),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 24),

              // Submit
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Get Quote & Submit',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressTile extends StatelessWidget {
  final Address? address;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;

  const _AddressTile({
    required this.address,
    required this.hint,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: address != null ? Colors.blue : Colors.grey.shade400,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: address != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          address!.label ?? address!.addressLine,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${address!.city}, ${address!.state}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    )
                  : Text(hint, style: TextStyle(color: Colors.grey.shade500)),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}
