import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/shop_sync.dart';

Widget productPhoto(
  String path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  final ImageProvider source = path.startsWith('/uploads/')
      ? NetworkImage(ShopApi.base.resolve(path).toString())
      : AssetImage(path);
  return Image(
    image: source,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (_, error, stack) => SizedBox(
      width: width,
      height: height,
      child: const Center(child: Icon(Icons.broken_image_outlined)),
    ),
  );
}

class ProductImage extends StatelessWidget {
  final Product product;
  const ProductImage({super.key, required this.product});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: productPhoto(
      product.photo,
      width: double.infinity,
      fit: BoxFit.cover,
    ),
  );
}
