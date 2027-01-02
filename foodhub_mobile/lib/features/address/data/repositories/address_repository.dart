import '../models/address.dart';

abstract interface class AddressRepository {
  Future<List<Address>> addresses();

  /// Tạo mới khi `id` là null, ngược lại thì cập nhật.
  Future<Address> saveAddress(Address address);
  Future<void> deleteAddress(String id);
}
