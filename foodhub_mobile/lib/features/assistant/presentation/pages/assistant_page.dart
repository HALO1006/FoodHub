import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/network/api_scope.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../auth/presentation/state/auth_scope.dart';
import '../../data/repositories/assistant_repository.dart';
import '../state/assistant_controller.dart';
import '../widgets/assistant_parts.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  static const int _maxLength = 500;

  late final AssistantController _chat = AssistantController(
    AssistantRepository(ApiScope.of(context)),
  );
  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    _chat.load();
  }

  @override
  void dispose() {
    _chat.dispose();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    if (!_chat.canAsk || _input.text.trim().isEmpty) return;
    _chat.ask(_input.text);
    _input.clear();
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa cuộc trò chuyện?'),
        content: const Text('Toàn bộ tin nhắn với trợ lý sẽ bị xóa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await _chat.clear();
    if (error != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final roles = AuthScope.watch(context).user?.roles ?? const <UserRole>[];
    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) => Scaffold(
        appBar: _buildAppBar(),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Expanded(child: _buildBody(roles)),
                  _buildInput(roles),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final online = _chat.available && _chat.loadError == null;
    return AppBar(
      titleSpacing: 0,
      centerTitle: false,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trợ Lý AI FoodHub',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 8,
                color: online
                    ? const Color(0xFF2E7D32)
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  _chat.loading
                      ? 'Đang kết nối...'
                      : online
                      ? 'Trực tuyến • Sẵn sàng hỗ trợ'
                      : 'Không hoạt động',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: online
                        ? const Color(0xFF2E7D32)
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Tải lại',
          icon: const Icon(Icons.refresh),
          onPressed: _chat.loading || _chat.answering ? null : _chat.load,
        ),
        PopupMenuButton<void>(
          tooltip: 'Thêm',
          itemBuilder: (_) => [
            PopupMenuItem(
              enabled: _chat.messages.isNotEmpty && !_chat.answering,
              onTap: _confirmClear,
              child: const Text('Xóa cuộc trò chuyện'),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(right: 12),
          child: CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.primaryDark,
            child: Icon(Icons.person_outline, size: 17, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(List<UserRole> roles) {
    if (_chat.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_chat.loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_chat.loadError!, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton(onPressed: _chat.load, child: const Text('Thử lại')),
          ],
        ),
      );
    }
    final isCustomer = roles.contains(UserRole.customer);
    final messages = _chat.messages;
    final children = <Widget>[
      const AssistantIntro(),
      const SizedBox(height: 10),
      SuggestionRow(
        questions: starterQuestions(roles),
        onAsk: _chat.canAsk ? _chat.ask : null,
      ),
      for (final (i, message) in messages.indexed) ...[
        if (i == 0 ||
            formatDate(messages[i - 1].time) != formatDate(message.time))
          DayLabel(message.time),
        message.fromUser
            ? UserBubble(message)
            : BotAnswer(message, isCustomer: isCustomer),
      ],
      if (_chat.answering) const TypingIndicator(),
      if (_chat.sendError != null)
        SendFailure(
          message: _chat.sendError!,
          onRetry: _chat.canAsk ? _chat.retry : null,
        ),
    ];
    // Cuộn ngược để luôn thấy tin mới nhất; nội dung ngắn vẫn bắt đầu từ trên.
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        reverse: true,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  Widget _buildInput(List<UserRole> roles) {
    final ready = _chat.available && _chat.loadError == null;
    final notice = !_chat.available
        ? 'Trợ lý AI chưa được bật trên máy chủ.'
        : _chat.loading || _chat.loadError != null
        ? 'Trợ lý AI có thể trả lời sai.'
        : _chat.remainingToday == 0
        ? 'Bạn đã dùng hết lượt hỏi hôm nay.'
        : 'Trợ lý AI có thể trả lời sai. Còn ${_chat.remainingToday} câu hôm nay.';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Column(
        children: [
          if (_chat.messages.isNotEmpty && _chat.canAsk) ...[
            SuggestionRow(
              questions: followUpQuestions(roles, _chat.messages),
              onAsk: _chat.ask,
            ),
            const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
            decoration: BoxDecoration(
              color: AppColors.muted,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    enabled: ready,
                    maxLength: _maxLength,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Nhắn cho FoodBot AI...',
                      counterText: '',
                      filled: false,
                      isCollapsed: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Gửi',
                  icon: const Icon(Icons.send, size: 20),
                  onPressed: _chat.canAsk ? _send : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            notice,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
