/// Represents a product item fetched from the products API.
class Product {
  const Product({
    required this.srNo,
    required this.category,
    required this.modelName,
    this.hsnSac = '',
    this.gst = 0,
  });

  final int srNo;
  final String category;
  final String modelName;
  final String hsnSac;
  final double gst;

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawSrNo = json['sr_no'];
    final rawHsnSac = json['hsn_sac'];
    final rawGst = json['gst'];
    return Product(
      srNo: rawSrNo is int ? rawSrNo : int.tryParse('$rawSrNo') ?? 0,
      category: (json['category'] as String? ?? '').trim(),
      modelName: (json['model_name'] as String? ?? '').trim(),
      hsnSac: rawHsnSac == null ? '' : rawHsnSac.toString().trim(),
      gst: rawGst is num ? rawGst.toDouble() : double.tryParse('$rawGst') ?? 0,
    );
  }
}
