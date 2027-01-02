import 'package:flutter/services.dart';
import 'package:invoice_app/models/order_details_model.dart';
import 'package:invoice_app/screen/invoice_detail_screen.dart';
import 'package:invoice_app/services/product_service.dart';
import 'package:material_ui/material_ui.dart';

/// Complete list of Indian states and union territories for autocomplete.
const List<String> kIndianStatesAndUTs = [
  'Andaman and Nicobar Islands',
  'Andhra Pradesh',
  'Arunachal Pradesh',
  'Assam',
  'Bihar',
  'Chandigarh',
  'Chhattisgarh',
  'Dadra and Nagar Haveli and Daman and Diu',
  'Delhi',
  'Goa',
  'Gujarat',
  'Haryana',
  'Himachal Pradesh',
  'Jammu and Kashmir',
  'Jharkhand',
  'Karnataka',
  'Kerala',
  'Ladakh',
  'Lakshadweep',
  'Madhya Pradesh',
  'Maharashtra',
  'Manipur',
  'Meghalaya',
  'Mizoram',
  'Nagaland',
  'Odisha',
  'Puducherry',
  'Punjab',
  'Rajasthan',
  'Sikkim',
  'Tamil Nadu',
  'Telangana',
  'Tripura',
  'Uttar Pradesh',
  'Uttarakhand',
  'West Bengal',
];

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  static final RegExp _tenDigitPhoneRegex = RegExp(r'^\d{10}$');
  static final RegExp _gstinRegex =
      RegExp(r'^(?=.*[A-Z])(?=.*\d)[A-Z0-9]{15}$');

  final _formKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _contactNoController = TextEditingController();
  final _gstinController = TextEditingController();
  final _stateController = TextEditingController();
  final _stateFocusNode = FocusNode();
  final _shipToAddressController = TextEditingController();

  bool _sameAsCompanyAddress = false;

  @override
  void initState() {
    super.initState();
    _addressController.addListener(_syncShipToAddress);
    ProductService.preloadProducts();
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
    _stateFocusNode.dispose();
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

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    bool alignLabelWithHint = false,
    String? helperText,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      counterText: '',
      alignLabelWithHint: alignLabelWithHint,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: colorScheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: colorScheme.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactField() {
    return TextFormField(
      controller: _contactNoController,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      maxLength: 10,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      decoration: _inputDecoration(
        label: 'Contact No',
        hint: '10-digit mobile number',
        icon: Icons.phone_outlined,
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) {
          return 'Please enter contact number';
        }
        if (!_tenDigitPhoneRegex.hasMatch(text)) {
          return 'Contact number must be 10 digits';
        }
        return null;
      },
    );
  }

  Widget _buildGstinField() {
    return TextFormField(
      controller: _gstinController,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.next,
      maxLength: 15,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
        _UpperCaseTextFormatter(),
        LengthLimitingTextInputFormatter(15),
      ],
      decoration: _inputDecoration(
        label: 'GSTIN (Optional)',
        hint: 'e.g. 24ABCDE1234F1Z5',
        icon: Icons.badge_outlined,
      ),
      validator: (value) {
        final text = value?.trim().toUpperCase() ?? '';
        if (text.isEmpty) return null;
        if (!_gstinRegex.hasMatch(text)) {
          return 'GSTIN must be 15 letters & numbers';
        }
        return null;
      },
    );
  }

  Widget _buildStateAutocompleteField() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colorScheme = Theme.of(context).colorScheme;
        return RawAutocomplete<String>(
          textEditingController: _stateController,
          focusNode: _stateFocusNode,
          optionsBuilder: (TextEditingValue textEditingValue) {
            final query = textEditingValue.text.trim().toLowerCase();
            if (query.isEmpty) return kIndianStatesAndUTs;

            final startsWith = kIndianStatesAndUTs
                .where((s) => s.toLowerCase().startsWith(query));
            final contains = kIndianStatesAndUTs.where(
              (s) =>
                  !s.toLowerCase().startsWith(query) &&
                  s.toLowerCase().contains(query),
            );
            return [...startsWith, ...contains];
          },
          fieldViewBuilder: (
            context,
            textEditingController,
            focusNode,
            onFieldSubmitted,
          ) {
            return TextFormField(
              controller: textEditingController,
              focusNode: focusNode,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: _inputDecoration(
                label: 'State',
                hint: 'Search Indian state',
                icon: Icons.map_outlined,
              ).copyWith(
                suffixIcon: const Icon(Icons.arrow_drop_down),
              ),
              validator: (value) {
                if ((value?.trim() ?? '').isEmpty) {
                  return 'Please select or enter state';
                }
                return null;
              },
              onFieldSubmitted: (_) => onFieldSubmitted(),
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(10),
                color: colorScheme.surface,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: 220,
                    maxWidth: constraints.maxWidth,
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.location_city_outlined,
                                size: 16,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  option,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        centerTitle: false,
        elevation: 0,
        backgroundColor: colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionHeader(
                      icon: Icons.storefront_outlined,
                      title: 'Order From',
                      subtitle: 'Buyer / party billing details',
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _companyNameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Company Name',
                        hint: 'Enter company name',
                        icon: Icons.business_outlined,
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
                      decoration: _inputDecoration(
                        label: 'Address',
                        hint: 'Enter billing address',
                        icon: Icons.location_on_outlined,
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
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 460) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _buildContactField()),
                              const SizedBox(width: 12),
                              Expanded(child: _buildGstinField()),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildContactField(),
                            const SizedBox(height: 14),
                            _buildGstinField(),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildStateAutocompleteField(),
                    const Divider(height: 40),
                    _buildSectionHeader(
                      icon: Icons.local_shipping_outlined,
                      title: 'Ship To',
                      subtitle: 'Delivery address for this invoice',
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      value: _sameAsCompanyAddress,
                      onChanged: _onSameAddressChanged,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Same as company address',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _shipToAddressController,
                      enabled: !_sameAsCompanyAddress,
                      minLines: 2,
                      maxLines: 3,
                      decoration: _inputDecoration(
                        label: 'Shipping Address',
                        hint: 'Enter delivery address',
                        icon: Icons.home_work_outlined,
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
                    const SizedBox(height: 28),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _proceedToInvoice,
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(
                          'Next: Create Invoice',
                          style: textTheme.titleSmall?.copyWith(
                            color: colorScheme.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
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
