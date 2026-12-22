import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../widgets/auth_scaffold.dart';

typedef _Section = ({String title, String body});

/// Nội dung là bản nháp cho đồ án; cần người có chuyên môn pháp lý xem lại trước khi phát hành app.
enum LegalDocument {
  terms('Điều khoản dịch vụ', [
    (
      title: '1. Phạm vi',
      body:
          'FoodHub kết nối khách hàng, nhà hàng và tài xế giao hàng. Khi tạo tài khoản hoặc sử dụng ứng dụng, bạn đồng ý với các điều khoản này.',
    ),
    (
      title: '2. Tài khoản',
      body:
          'Bạn cần cung cấp thông tin chính xác, giữ kín mật khẩu và chịu trách nhiệm về hoạt động trên tài khoản của mình. Tài khoản tài xế và nhà hàng cần được quản trị viên duyệt trước khi hoạt động.',
    ),
    (
      title: '3. Đặt hàng và hủy đơn',
      body:
          'Giá món, phí giao hàng và khoản giảm giá được hiển thị trước khi bạn xác nhận. Bạn có thể hủy đơn khi nhà hàng chưa bắt đầu chuẩn bị. Nhà hàng có thể từ chối đơn và phải nêu lý do.',
    ),
    (
      title: '4. Thanh toán và hoàn tiền',
      body:
          'Bạn có thể thanh toán khi nhận hàng hoặc qua cổng thanh toán được hỗ trợ. Đơn đã thanh toán trực tuyến mà không được giao sẽ được quản trị viên xem xét hoàn tiền.',
    ),
    (
      title: '5. Hành vi không được phép',
      body:
          'Không đặt đơn giả, gian lận khuyến mãi, mạo danh người khác, đăng nội dung xúc phạm hoặc can thiệp trái phép vào hệ thống. Tài khoản vi phạm có thể bị khóa.',
    ),
    (
      title: '6. Trách nhiệm',
      body:
          'Nhà hàng chịu trách nhiệm về chất lượng và an toàn thực phẩm. Tài xế chịu trách nhiệm giao đúng đơn. FoodHub hỗ trợ xử lý khi có khiếu nại.',
    ),
    (
      title: '7. Thay đổi điều khoản',
      body:
          'FoodHub có thể cập nhật điều khoản. Thay đổi quan trọng sẽ được thông báo trong ứng dụng.',
    ),
  ]),
  privacy('Chính sách bảo mật', [
    (
      title: '1. Thông tin được thu thập',
      body:
          'Họ tên, email, số điện thoại, địa chỉ giao hàng, lịch sử đơn hàng và đánh giá của bạn. Với tài xế, FoodHub nhận thêm vị trí trong lúc giao hàng.',
    ),
    (
      title: '2. Đăng nhập bằng Google hoặc GitHub',
      body:
          'FoodHub chỉ nhận tên, email và ảnh đại diện từ tài khoản của bạn, cùng mã định danh để nhận ra bạn ở lần sau. FoodHub không biết mật khẩu Google hoặc GitHub của bạn.',
    ),
    (
      title: '3. Mục đích sử dụng',
      body:
          'Để tạo tài khoản, xử lý và giao đơn hàng, gửi mã đặt lại mật khẩu, hỗ trợ khi có sự cố và ngăn chặn gian lận.',
    ),
    (
      title: '4. Chia sẻ thông tin',
      body:
          'Nhà hàng và tài xế chỉ nhận thông tin cần thiết để hoàn thành đơn của bạn. Cổng thanh toán nhận mã đơn và số tiền. FoodHub không bán thông tin cá nhân.',
    ),
    (
      title: '5. Bảo vệ thông tin',
      body:
          'Mật khẩu được mã hóa một chiều, không ai đọc lại được. Phiên đăng nhập được lưu trong vùng lưu trữ an toàn của thiết bị.',
    ),
    (
      title: '6. Quyền của bạn',
      body:
          'Bạn có thể yêu cầu xem, sửa hoặc xóa thông tin cá nhân bằng cách liên hệ nhóm phát triển FoodHub. Một số dữ liệu đơn hàng có thể được giữ lại để giải quyết khiếu nại.',
    ),
  ]);

  const LegalDocument(this.title, this.sections);

  final String title;
  final List<_Section> sections;
}

/// Trang đọc điều khoản dịch vụ hoặc chính sách bảo mật.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: document.title,
      showAvatar: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cập nhật ngày 23/12/2026',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          for (final section in document.sections) ...[
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                section.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              section.body,
              style: const TextStyle(fontSize: 14.5, height: 1.55),
            ),
          ],
        ],
      ),
    );
  }
}
