import '../../../../core/network/api_client.dart';
import '../models/assistant_models.dart';

class AssistantRepository {
  const AssistantRepository(this._api);

  static const String _path = '/assistant/messages';

  /// Trợ lý có thể phải tra cứu nhiều lần nên cần chờ lâu hơn API thường.
  static const Duration _answerTimeout = Duration(minutes: 3);

  final ApiClient _api;

  Future<AssistantChat> load() async =>
      AssistantChat.fromJson(await _api.get(_path));

  Future<AssistantAnswer> ask(String question) async =>
      AssistantAnswer.fromJson(
        await _api.post(
          _path,
          body: {'content': question},
          receiveTimeout: _answerTimeout,
        ),
      );

  Future<void> clear() => _api.delete(_path);
}
