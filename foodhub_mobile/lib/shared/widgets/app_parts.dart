import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Khung thẻ trắng.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.divider),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

/// Thẻ có tiêu đề và nút tùy chọn ở góc phải.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Các dòng "nhãn: giá trị" của màn chi tiết; bỏ qua giá trị null.
class InfoRows extends StatelessWidget {
  const InfoRows(this.rows, {super.key});

  final Map<String, String?> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final MapEntry(:key, :value) in rows.entries)
          if (value != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      key,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      value,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Một dòng phụ có icon trong thẻ danh sách.
class IconLine extends StatelessWidget {
  const IconLine(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hàng đầu của thẻ danh sách: icon, tên và nhãn trạng thái.
class CardHeading extends StatelessWidget {
  const CardHeading({
    super.key,
    required this.icon,
    required this.title,
    required this.badge,
  });

  final IconData icon;
  final String title;
  final Widget badge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primarySoft,
          child: Icon(icon, size: 20, color: AppColors.primaryDark),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              badge,
            ],
          ),
        ),
      ],
    );
  }
}

/// Xếp các phần tử thành 1 đến 3 cột tùy bề rộng.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 340,
    this.maxColumns = 3,
  });

  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = ((constraints.maxWidth + _gap) / (minItemWidth + _gap))
            .floor()
            .clamp(1, maxColumns);
        final width = (constraints.maxWidth - _gap * (columns - 1)) / columns;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final child in children)
              // Trừ sai số làm tròn để không bị xuống dòng.
              SizedBox(width: width - 0.01, child: child),
          ],
        );
      },
    );
  }
}

/// Nút trong thẻ và thanh thao tác, chia đều bề ngang.
class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ],
    );
  }
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isDanger = false,
    this.isPrimary = false,
    this.isLarge = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isDanger;
  final bool isPrimary;

  /// Nút cao, dễ bấm bằng một tay; nhãn dài được xuống dòng.
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.radius),
    );
    final size = Size(0, isLarge ? 60 : 44);
    final text = TextStyle(
      fontFamily: 'BeVietnamPro',
      fontSize: isLarge ? 17 : 14,
      fontWeight: isLarge ? FontWeight.w700 : FontWeight.w600,
    );
    final child = Text(
      label,
      maxLines: isLarge ? 2 : 1,
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
    );
    if (isPrimary) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: size,
          elevation: 0,
          textStyle: text,
        ),
        child: child,
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: size,
        shape: shape,
        textStyle: text,
        foregroundColor: isDanger ? AppColors.error : AppColors.text,
        side: BorderSide(
          color: isDanger
              ? AppColors.error.withValues(alpha: 0.4)
              : AppColors.mutedDark,
        ),
      ),
      child: child,
    );
  }
}

/// Khung màn chi tiết và biểu mẫu: nội dung ở giữa, thao tác cố định phía dưới.
class DetailScaffold extends StatelessWidget {
  const DetailScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
  });

  final String title;
  final Widget body;
  final List<Widget> actions;

  static const double maxWidth = 720;

  static Widget _centered(Widget child) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
      bottomNavigationBar: actions.isEmpty
          ? null
          : Material(
              color: AppColors.surface,
              shape: const Border(top: BorderSide(color: AppColors.divider)),
              child: SafeArea(
                minimum: const EdgeInsets.all(12),
                child: _centered(ActionRow(children: actions)),
              ),
            ),
    );
  }
}

/// Các khối nội dung của màn chi tiết, cách đều nhau.
class DetailBody extends StatelessWidget {
  const DetailBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: DetailScaffold._centered(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
