import 'package:material_ui/material_ui.dart';

import 'api_client.dart';

/// Đưa [ApiClient] đến các màn hình.
class ApiScope extends InheritedWidget {
  const ApiScope({super.key, required this.client, required super.child});

  final ApiClient client;

  static ApiClient of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ApiScope>()!.client;

  @override
  bool updateShouldNotify(ApiScope oldWidget) => client != oldWidget.client;
}
