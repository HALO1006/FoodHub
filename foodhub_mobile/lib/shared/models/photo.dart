import 'dart:typed_data';

/// Ảnh đã có trên máy chủ ([url]) hoặc vừa chọn từ máy, chưa tải lên ([bytes]).
class Photo {
  const Photo({this.url, this.bytes});

  final String? url;
  final Uint8List? bytes;
}
