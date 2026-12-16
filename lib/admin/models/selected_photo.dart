import 'dart:typed_data';

class SelectedPhoto {
  final String extension;
  final Uint8List bytes;

  const SelectedPhoto(this.extension, this.bytes);
}
