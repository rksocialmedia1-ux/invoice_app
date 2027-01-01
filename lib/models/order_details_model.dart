/// Customer order-from and shipping details shown on the invoice PDF.
class OrderDetails {
  const OrderDetails({
    required this.companyName,
    required this.address,
    required this.contactNo,
    this.gstin = '',
    required this.state,
    required this.shipToAddress,
  });

  final String companyName;
  final String address;
  final String contactNo;
  final String gstin;
  final String state;
  final String shipToAddress;
}
