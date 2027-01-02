import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../models/photo.dart';
import 'app_parts.dart';

/// Mở thư viện ảnh; trả về null khi người dùng không chọn hoặc không mở được.
Future<Uint8List?> pickPhoto(
  BuildContext context, {
  required double maxSize,
}) async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: maxSize,
      maxHeight: maxSize,
    );
    return await file?.readAsBytes();
  } on PlatformException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được thư viện ảnh.')),
      );
    }
    return null;
  }
}

/// Ảnh lấp đầy khung; chưa có ảnh hoặc tải lỗi thì hiện [icon].
class PhotoView extends StatelessWidget {
  const PhotoView({super.key, required this.photo, required this.icon});

  final Photo? photo;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AppColors.primarySoft,
      child: Center(child: Icon(icon, color: AppColors.primaryDark)),
    );
    final bytes = photo?.bytes;
    final url = photo?.url;
    final provider = bytes != null
        ? MemoryImage(bytes)
        : url != null
        ? NetworkImage(url)
        : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: SizedBox.expand(
        child: provider == null
            ? placeholder
            : Image(
                image: provider as ImageProvider,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Khung ảnh kèm nút chọn, dùng trong biểu mẫu.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.label,
    required this.photo,
    required this.icon,
    required this.onPicked,
    this.aspectRatio = 16 / 9,
  });

  final String label;
  final Photo? photo;
  final IconData icon;
  final ValueChanged<Photo> onPicked;
  final double aspectRatio;

  Future<void> _pick(BuildContext context) async {
    final bytes = await pickPhoto(context, maxSize: 1280);
    if (bytes != null && context.mounted) onPicked(Photo(bytes: bytes));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        AspectRatio(
          aspectRatio: aspectRatio,
          child: PhotoView(photo: photo, icon: icon),
        ),
        const SizedBox(height: 8),
        AppButton(
          label: photo == null ? 'Chọn ảnh' : 'Đổi ảnh',
          onPressed: () => _pick(context),
        ),
      ],
    );
  }
}
