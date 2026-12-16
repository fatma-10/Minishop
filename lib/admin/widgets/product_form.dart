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
  late final Map<String, dynamic> data;
  bool saving = false;
  bool picking = false;
  String? error;
  SelectedPhoto? selected;

  @override
  void initState() {
    super.initState();
    data = widget.product?.toJson() ?? {'id': widget.sync.nextId};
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

  Widget field(String key, String label) => TextFormField(
    initialValue: key == 'price'
        ? data[key]?.toString().replaceAll('.', ',') ?? ''
        : data[key]?.toString() ?? '',
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return 'Champ obligatoire';
      if (key == 'stock') {
        final number = int.tryParse(text);
        if (number == null || number < 0) {
          return 'Saisissez un entier positif ou nul.';
        }
        data[key] = number;
      } else if (key == 'price') {
        final number = double.tryParse(text.replaceAll(',', '.'));
        if (number == null || !number.isFinite || number < 0) {
          return 'Saisissez un prix positif ou nul.';
        }
        data[key] = number;
      } else {
        data[key] = text;
      }
      return null;
    },
  );

  Widget choice(String key, String label, List<String> choices) {
    final options = choices.toSet();
    data[key] ??= options.first;
    options.add(data[key]);
    return DropdownButtonFormField<String>(
      initialValue: data[key],
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in options)
          DropdownMenuItem(value: v, child: Text(v.split('/').last)),
      ],
      onChanged: (v) => setState(() => data[key] = v),
    );
  }

  Widget photoField() {
    return Column(
      children: [
        if (selected == null) choice('photo', 'Photo', productPhotos),
        const SizedBox(height: 12),
        if (selected == null)
          productPhoto(data['photo'], height: 100, fit: BoxFit.contain)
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
      final values = Map<String, dynamic>.from(data);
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
              field('title', 'Nom du produit'),
              field('titleAr', 'Nom en arabe'),
              field('description', 'Description'),
              field('price', 'Prix (DT)'),
              field('stock', 'Quantité en stock'),
              choice('category', 'Catégorie', productCategories),
              choice('region', 'Région', productRegions),
              field('producer', 'Producteur'),
              field('season', 'Saison'),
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
