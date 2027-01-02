import '../../../../shared/models/photo.dart';

class CustomerProfile {
  const CustomerProfile({
    required this.fullName,
    required this.email,
    required this.phone,
    this.avatar,
  });

  final String fullName;
  final String email;
  final String phone;
  final Photo? avatar;
}
