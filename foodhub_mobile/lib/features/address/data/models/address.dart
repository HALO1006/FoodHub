class Address {
  const Address({
    this.id,
    this.label = '',
    required this.recipientName,
    required this.recipientPhone,
    required this.streetAddress,
    this.ward = '',
    this.district = '',
    required this.city,
    this.note = '',
    this.isDefault = false,
  });

  /// Null khi địa chỉ chưa được lưu.
  final String? id;

  /// Tên gợi nhớ, ví dụ "Nhà" hoặc "Văn phòng".
  final String label;
  final String recipientName;
  final String recipientPhone;
  final String streetAddress;
  final String ward;
  final String district;
  final String city;
  final String note;
  final bool isDefault;

  String get full => [
    streetAddress,
    ward,
    district,
    city,
  ].where((part) => part.isNotEmpty).join(', ');

  Address copyWith({String? id, bool? isDefault}) => Address(
    id: id ?? this.id,
    label: label,
    recipientName: recipientName,
    recipientPhone: recipientPhone,
    streetAddress: streetAddress,
    ward: ward,
    district: district,
    city: city,
    note: note,
    isDefault: isDefault ?? this.isDefault,
  );
}
