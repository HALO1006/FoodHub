import 'package:flutter/foundation.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../data/models/assistant_models.dart';
import '../../data/repositories/assistant_repository.dart';

class AssistantController extends ChangeNotifier {
  AssistantController(this._repository);

  final AssistantRepository _repository;

  List<AssistantMessage> messages = const [];
  bool loading = true;
  bool answering = false;
  bool available = true;
  int remainingToday = 0;

  /// Không tải được cuộc trò chuyện.
  String? loadError;

  /// Câu hỏi cuối chưa được trả lời, để thử lại.
  String? failedQuestion;
  String? sendError;

  bool _disposed = false;

  bool get canAsk => available && !loading && !answering && remainingToday > 0;

  Future<void> load() async {
    loading = true;
    loadError = null;
    _notify();
    try {
      final chat = await _repository.load();
      messages = chat.messages;
      available = chat.available;
      remainingToday = chat.remainingToday;
    } on ApiException catch (e) {
      loadError = e.message;
    }
    loading = false;
    _notify();
  }

  Future<void> ask(String text) async {
    final question = text.trim();
    if (question.isEmpty || !canAsk) return;
    _dropFailedQuestion();
    messages = [
      ...messages,
      AssistantMessage(content: question, fromUser: true, time: DateTime.now()),
    ];
    answering = true;
    _notify();
    try {
      final result = await _repository.ask(question);
      messages = [...messages, result.answer];
      remainingToday = result.remainingToday;
    } on ApiException catch (e) {
      failedQuestion = question;
      sendError = e.message;
      if (e.code == 'ASSISTANT_LIMIT_REACHED') remainingToday = 0;
      if (e.code == 'ASSISTANT_NOT_CONFIGURED') available = false;
    }
    answering = false;
    _notify();
  }

  Future<void> retry() async {
    final question = failedQuestion;
    if (question != null) await ask(question);
  }

  /// Trả về thông báo lỗi, hoặc null khi xóa thành công.
  Future<String?> clear() async {
    try {
      await _repository.clear();
    } on ApiException catch (e) {
      return e.message;
    }
    messages = const [];
    failedQuestion = null;
    sendError = null;
    _notify();
    return null;
  }

  void _dropFailedQuestion() {
    if (failedQuestion == null) return;
    messages = messages.sublist(0, messages.length - 1);
    failedQuestion = null;
    sendError = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
