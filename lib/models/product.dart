class Product {
  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final double? rating;
  final int stock;
  final String region;
  final String producer;
  final String season;
  final String photo;
  final String titleAr;
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    this.rating,
    required this.stock,
    required this.region,
    required this.producer,
    required this.season,
    required this.photo,
    required this.titleAr,
  });
  bool get inStock => stock > 0;
  String get formattedPrice =>
      '${price.toStringAsFixed(2).replaceAll('.', ',')} DT';
}