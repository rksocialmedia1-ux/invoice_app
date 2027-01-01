import 'package:flutter/services.dart';
import 'package:invoice_app/models/order_details_model.dart';
import 'package:invoice_app/screen/invoice_detail_screen.dart';
import 'package:material_ui/material_ui.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _contactNoController = TextEditingController();
  final _gstinController = TextEditingController();
  final _stateController = TextEditingController();
  final _shipToAddressController = TextEditingController();

  bool _sameAsCompanyAddress = false;

  @override
  void initState() {
    super.initState();
    _addressController.addListener(_syncShipToAddress);
  }

  @override
  void dispose() {
    _addressController
      ..removeListener(_syncShipToAddress)
      ..dispose();
    _companyNameController.dispose();
    _contactNoController.dispose();
    _gstinController.dispose();
    _stateController.dispose();
    _shipToAddressController.dispose();
    super.dispose();
  }

  void _syncShipToAddress() {
    if (_sameAsCompanyAddress) {
      _shipToAddressController.text = _addressController.text;
    }
  }

  void _onSameAddressChanged(bool? value) {
    final checked = value ?? false;
    setState(() {
      _sameAsCompanyAddress = checked;
      if (checked) {
        _shipToAddressController.text = _addressController.text;
      }
    });
  }

  void _proceedToInvoice() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final address = _addressController.text.trim();
    final shipToAddress = _sameAsCompanyAddress
        ? address
        : _shipToAddressController.text.trim();

    final orderDetails = OrderDetails(
      companyName: _companyNameController.text.trim(),
      address: address,
      contactNo: _contactNoController.text.trim(),
      gstin: _gstinController.text.trim().toUpperCase(),
      state: _stateController.text.trim(),
      shipToAddress: shipToAddress,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceDetailScreen(orderDetails: orderDetails),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Order From',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _companyNameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Company Name',
                                hintText: 'Enter company name',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.business_outlined),
                              ),
                              validator: (value) {
                                if ((value?.trim() ?? '').isEmpty) {
                                  return 'Please enter company name';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _addressController,
                              minLines: 2,
                              maxLines: 3,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Address',
                                hintText: 'Enter company address',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.location_on_outlined),
                                alignLabelWithHint: true,
                              ),
                              validator: (value) {
                                if ((value?.trim() ?? '').isEmpty) {
                                  return 'Please enter address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _contactNoController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[\d+\-\s]'),
                                ),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Contact No',
                                hintText: 'Enter contact number',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (value) {
                                if ((value?.trim() ?? '').isEmpty) {
                                  return 'Please enter contact number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _gstinController,
                              textCapitalization: TextCapitalization.characters,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'GSTIN (Optional)',
                                hintText: 'Enter GSTIN',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _stateController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'State',
                                hintText: 'Enter state',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.map_outlined),
                              ),
                              validator: (value) {
                                if ((value?.trim() ?? '').isEmpty) {
                                  return 'Please enter state';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Ship To',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            CheckboxListTile(
                              value: _sameAsCompanyAddress,
                              onChanged: _onSameAddressChanged,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text('Same as company address'),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _shipToAddressController,
                              enabled: !_sameAsCompanyAddress,
                              minLines: 2,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Shipping Address',
                                hintText: 'Enter shipping address',
                                border: OutlineInputBorder(),
                                prefixIcon:
                                    Icon(Icons.local_shipping_outlined),
                                alignLabelWithHint: true,
                              ),
                              validator: (value) {
                                if (!_sameAsCompanyAddress &&
                                    (value?.trim() ?? '').isEmpty) {
                                  return 'Please enter shipping address';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _proceedToInvoice,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Next: Create Invoice'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
