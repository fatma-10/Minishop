import 'dart:async';
import 'dart:js_interop';

import '../models/selected_photo.dart';

import 'package:web/web.dart' as web;

import '../../models/product_photo.dart';

Future<SelectedPhoto?> pickPhoto() async {
  final picker = web.HTMLInputElement();
  picker.type = 'file';
  picker.accept = '.jpg,.jpeg,.png,.webp';
  // Chrome sends a different event when the user cancels.
  final chosen = Completer<web.File?>();
  picker.onChange.first.then((_) => chosen.complete(picker.files?.item(0)));
  picker.addEventListener(
    'cancel',
    ((web.Event event) => chosen.complete(null)).toJS,
  );
  picker.click();
  final file = await chosen.future;
  if (file == null) return null;
  final extension = file.name.split('.').last.toLowerCase();
  if (!file.name.contains('.') ||
      !photoTypes.containsKey(extension) ||
      (file.type.isNotEmpty && file.type != photoTypes[extension])) {
    throw const FormatException('Choisissez une image JPG, PNG ou WebP.');
  }
  if (file.size > maxPhotoBytes) {
    throw const FormatException('Choisissez une image de 5 Mo maximum.');
  }
  final bytes = (await file.arrayBuffer().toDart).toDart.asUint8List();
  if (!matchesPhoto(extension, bytes)) {
    throw const FormatException(
      'Le contenu du fichier ne correspond pas à son format.',
    );
  }
  return SelectedPhoto(extension, bytes);
}
