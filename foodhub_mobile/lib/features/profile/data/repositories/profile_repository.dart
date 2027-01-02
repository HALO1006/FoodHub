import '../models/customer_profile.dart';

abstract interface class ProfileRepository {
  Future<CustomerProfile> profile();

  /// Email không đổi được.
  Future<CustomerProfile> updateProfile(CustomerProfile profile);
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
