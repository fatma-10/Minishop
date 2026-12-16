const maxPhotoBytes = 5 * 1024 * 1024;
const photoTypes = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
};

// Check the file signature too, since a filename can be changed.
bool matchesPhoto(String extension, List<int> bytes) {
  bool starts(List<int> signature, [int offset = 0]) {
    if (bytes.length < offset + signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[offset + i] != signature[i]) return false;
    }
    return true;
  }

  switch (extension) {
    case 'jpg':
    case 'jpeg':
      return bytes.length > 12 && starts([255, 216, 255]);
    case 'png':
      return bytes.length > 32 &&
          starts([137, 80, 78, 71, 13, 10, 26, 10]) &&
          starts('IHDR'.codeUnits, 12);
    case 'webp':
      return bytes.length > 20 &&
          starts('RIFF'.codeUnits) &&
          starts('WEBPVP8'.codeUnits, 8);
    default:
      return false;
  }
}
