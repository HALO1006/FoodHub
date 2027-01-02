import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> callPhone(BuildContext context, String phone) async {
  var opened = false;
  try {
    opened = await launchUrl(Uri(scheme: 'tel', path: phone));
  } on PlatformException {
    // Máy không có ứng dụng gọi điện: báo số để người dùng tự gọi.
  }
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Không mở được cuộc gọi. Số điện thoại: $phone')),
  );
}
