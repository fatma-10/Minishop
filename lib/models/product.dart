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

  // Check the shared JSON before creating a product for either app.
  factory Product.fromJson(Map<String, dynamic> json) {
    String requiredText(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Missing or invalid $key');
      }
      return value;
    }

    final id = json['id'];
    final stock = json['stock'];
    final price = json['price'];
    final rating = json['rating'];
    if (id is! int || id <= 0 || id > 9007199254740991) {
      throw const FormatException('Invalid product ID');
    }
    if (stock is! int || stock < 0 || stock > 2147483647) {
      throw const FormatException('Invalid stock');
    }
    if (price is! num || !price.isFinite || price < 0 || price > 1e12) {
      throw const FormatException('Invalid price');
    }
    if (rating != null &&
        (rating is! num || !rating.isFinite || rating < 0 || rating > 5)) {
      throw const FormatException('Rating must be between 0 and 5');
    }
    return Product(
      id: id,
      title: requiredText('title'),
      titleAr: requiredText('titleAr'),
      description: requiredText('description'),
      category: requiredText('category'),
      price: price.toDouble(),
      rating: (rating as num?)?.toDouble(),
      stock: stock,
      region: requiredText('region'),
      producer: requiredText('producer'),
      season: requiredText('season'),
      photo: requiredText('photo'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'titleAr': titleAr,
    'description': description,
    'category': category,
    'price': price,
    'rating': rating,
    'stock': stock,
    'region': region,
    'producer': producer,
    'season': season,
    'photo': photo,
  };
  String get formattedPrice =>
      '${price.toStringAsFixed(2).replaceAll('.', ',')} DT';
}
