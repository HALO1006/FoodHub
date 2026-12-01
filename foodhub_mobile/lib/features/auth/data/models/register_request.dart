class RegisterRequest {
  const RegisterRequest({
    required this.fullName,
    required this.phone,
    required this.email,
    required this.password,
  });

  final String fullName;
  final String phone;
  final String email;
  final String password;

  /// Không gửi `role`: máy chủ mặc định là khách hàng.
  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'phone': phone,
    'email': email,
    'password': password,
  };
}
