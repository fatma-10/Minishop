import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../services/shop_sync.dart';
import '../../widgets/product_image.dart';
import '../models/selected_photo.dart';
import '../utils/photo_picker.dart'
    if (dart.library.js_interop) '../utils/photo_picker_web.dart';
import '../utils/dashboard_stats.dart';
import 'dashboard_card.dart';

class ProductForm extends StatefulWidget {
  final ShopSync sync;
  final Product? product;
  const ProductForm(this.sync, this.product, {super.key});
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final form = GlobalKey<FormState>();
  late final int id;
  late String category, region, photo;
  late String title, titleAr, description, producer, season;
  late double price;
  late int stock;
  bool saving = false;
  bool picking = false;
  String? error;
  SelectedPhoto? selected;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    id = product?.id ?? widget.sync.nextId;
    category = product?.category ?? productCategories.first;
    region = product?.region ?? productRegions.first;
    photo = product?.photo ?? productPhotos.first;
  }

  Future<void> choosePhoto() async {
    setState(() {
      picking = true;
      error = null;
    });
    try {
      final file = await pickPhoto();
      if (file == null || !mounted) return;
      // Decode a small preview before accepting a new selection.
      final codec = await ui.instantiateImageCodec(
        file.bytes,
        targetWidth: 180,
      );
      try {
        (await codec.getNextFrame()).image.dispose();
      } finally {
        codec.dispose();
      }
      if (mounted) setState(() => selected = file);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message
              : 'Lecture impossible. Choisissez une autre image.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  String? requiredText(String? value) {
    if (value == null || value.trim().isEmpty) return 'Champ obligatoire';
    return null;
  }

  Widget field(String label, String? initial, ValueChanged<String> saveValue) {
    return TextFormField(
      initialValue: initial,
      decoration: InputDecoration(labelText: label),
      validator: requiredText,
      onSaved: (value) => saveValue(value!.trim()),
    );
  }

  Widget priceField() {
    return TextFormField(
      initialValue: widget.product?.price.toString().replaceAll('.', ','),
      decoration: const InputDecoration(labelText: 'Prix (DT)'),
      validator: (value) {
        final error = requiredText(value);
        if (error != null) return error;
        final number = double.tryParse(value!.trim().replaceAll(',', '.'));
        if (number == null || !number.isFinite || number < 0) {
          return 'Saisissez un prix positif ou nul.';
        }
        return null;
      },
      onSaved: (value) =>
          price = double.parse(value!.trim().replaceAll(',', '.')),
    );
  }

  Widget stockField() {
    return TextFormField(
      initialValue: widget.product?.stock.toString(),
      decoration: const InputDecoration(labelText: 'Quantité en stock'),
      validator: (value) {
        final error = requiredText(value);
        if (error != null) return error;
        final number = int.tryParse(value!.trim());
        if (number == null || number < 0) {
          return 'Saisissez un entier positif ou nul.';
        }
        return null;
      },
      onSaved: (value) => stock = int.parse(value!.trim()),
    );
  }

  Widget choice(
    String label,
    List<String> choices,
    String current,
    ValueChanged<String> change,
  ) {
    // An uploaded photo may be absent from the original catalogue.
    final options = choices.toSet();
    options.add(current);
    return DropdownButtonFormField<String>(
      initialValue: current,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in options)
          DropdownMenuItem(value: v, child: Text(v.split('/').last)),
      ],
      onChanged: (value) {
        if (value != null) setState(() => change(value));
      },
    );
  }

  Widget photoField() {
    return Column(
      children: [
        if (selected == null)
          choice('Photo', productPhotos, photo, (v) => photo = v),
        const SizedBox(height: 12),
        if (selected == null)
          productPhoto(photo, height: 100, fit: BoxFit.contain)
        else
          Image.memory(selected!.bytes, height: 100, fit: BoxFit.contain),
        Wrap(
          children: [
            OutlinedButton.icon(
              onPressed: picking || saving ? null : choosePhoto,
              icon: const Icon(Icons.upload_outlined),
              label: const Text('Importer une image'),
            ),
            if (selected != null)
              TextButton(
                onPressed: saving
                    ? null
                    : () => setState(() => selected = null),
                child: const Text('Annuler la sélection'),
              ),
          ],
        ),
        const Text(
          'JPG, JPEG, PNG ou WebP · 5 Mo maximum',
          style: TextStyle(color: muted, fontSize: 12),
        ),
      ],
    );
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      form.currentState!.save();
      final values = {
        'id': id,
        'title': title,
        'titleAr': titleAr,
        'description': description,
        'price': price,
        'stock': stock,
        'category': category,
        'region': region,
        'producer': producer,
        'season': season,
        'photo': photo,
        'rating': widget.product?.rating,
      };
      // Upload first so the product only stores the server's relative path.
      final file = selected;
      if (file != null) {
        final result = await widget.sync.api.request(
          'POST',
          '/upload?ext=${file.extension}',
          file.bytes,
        );
        if (!mounted) return;
        values['photo'] = result['path'];
      }
      final product = Product.fromJson(values);
      if (widget.product == null) {
        await widget.sync.change('POST', '/products', product);
      } else {
        await widget.sync.change('PUT', '/products/${product.id}', product);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.product == null ? 'Produit ajouté.' : 'Produit modifié.',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Enregistrement impossible. Vérifiez les données du produit et la connexion au serveur.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.product == null ? 'Ajouter un produit' : 'Modifier le produit',
    ),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field('Nom du produit', widget.product?.title, (v) => title = v),
              field(
                'Nom en arabe',
                widget.product?.titleAr,
                (v) => titleAr = v,
              ),
              field(
                'Description',
                widget.product?.description,
                (v) => description = v,
              ),
              priceField(),
              stockField(),
              choice(
                'Catégorie',
                productCategories,
                category,
                (v) => category = v,
              ),
              choice('Région', productRegions, region, (v) => region = v),
              field(
                'Producteur',
                widget.product?.producer,
                (v) => producer = v,
              ),
              field('Saison', widget.product?.season, (v) => season = v),
              photoField(),
            ],
          ),
        ),
      ),
    ),
    actions: [
      if (error != null) Text(error!, style: const TextStyle(color: coral)),
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: saving || picking ? null : save,
        child: Text(saving ? 'Enregistrement…' : 'Enregistrer'),
      ),
    ],
  );
}
