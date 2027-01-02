import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/progress_steps.dart';
import '../../data/models/delivery.dart';

/// Các bước giao hàng, tô màu đến bước hiện tại.
class DeliverySteps extends StatelessWidget {
  const DeliverySteps({super.key, required this.status});

  final DeliveryStatus status;

  static const _labels = ['Đến nhà hàng lấy món', 'Giao đến khách', 'Đã giao'];

  @override
  Widget build(BuildContext context) {
    final current = switch (status) {
      DeliveryStatus.inTransit => 1,
      DeliveryStatus.delivered => 3,
      _ => 0,
    };
    return ProgressSteps(labels: _labels, current: current);
  }
}
