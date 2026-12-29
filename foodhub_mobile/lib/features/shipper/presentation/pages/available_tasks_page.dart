import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../shared/models/page_result.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/delivery.dart';
import '../../data/models/shipper_event.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/delivery_card.dart';
import 'delivery_detail_page.dart';

/// Tab "Đơn mới": các đơn sẵn sàng giao mà shipper có thể nhận.
class AvailableTasksPage extends StatefulWidget {
  const AvailableTasksPage({super.key, required this.repository});

  final ShipperRepository repository;

  @override
  State<AvailableTasksPage> createState() => _AvailableTasksPageState();
}

class _AvailableTasksPageState extends State<AvailableTasksPage>
    with ActionRunner {
  late final _tasks = PageLoader<Delivery>(_fetch)..load();
  late final StreamSubscription<ShipperEvent> _events;
  bool _isAccepting = true;

  @override
  void initState() {
    super.initState();
    _events = widget.repository.events.listen((event) {
      if (event is TaskAdded || event is TaskRemoved || event is Reconnected) {
        _tasks.load();
      }
    });
  }

  @override
  void dispose() {
    _events.cancel();
    _tasks.dispose();
    super.dispose();
  }

  Future<PageResult<Delivery>> _fetch(int page) async {
    final dashboard = await widget.repository.dashboard();
    _isAccepting = dashboard.isAccepting;
    return widget.repository.availableTasks(page: page);
  }

  Future<void> _turnOn() async {
    final saved = await perform(
      () => widget.repository.setAccepting(isAccepting: true),
      success: 'Đã bật nhận đơn',
    );
    if (saved != null && mounted) await _tasks.load();
  }

  Future<void> _accept(Delivery task) async {
    var isTaken = false;
    final accepted = await perform(() async {
      try {
        return await widget.repository.accept(task.id);
      } on ApiException catch (error) {
        isTaken = error.code == Delivery.takenCode;
        rethrow;
      }
    }, success: 'Đã nhận đơn ${task.orderCode}');
    if (!mounted) return;
    if (accepted != null) {
      await openDelivery(context, widget.repository, accepted.id);
    } else if (!isTaken) {
      return;
    }
    if (mounted) await _tasks.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tasks,
      builder: (context, _) {
        if (!_isAccepting && _tasks.error == null) {
          return PageBody(
            onRefresh: _tasks.load,
            children: [
              StateMessage(
                icon: Icons.bedtime_outlined,
                message: 'Bạn đang tạm nghỉ. Bật nhận đơn để xem các đơn mới.',
                actionLabel: 'Bật nhận đơn',
                isProminent: true,
                onRetry: isBusy ? null : _turnOn,
              ),
            ],
          );
        }
        return PagedListView<Delivery>(
          loader: _tasks,
          filters: const [],
          emptyMessage: 'Chưa có đơn nào cần giao. Kéo xuống để tải lại.',
          itemBuilder: (task) => DeliveryCard(
            key: ValueKey(task.id),
            delivery: task,
            action: AppButton(
              label: 'Nhận đơn',
              isPrimary: true,
              isLarge: true,
              onPressed: isBusy ? null : () => _accept(task),
            ),
          ),
        );
      },
    );
  }
}
