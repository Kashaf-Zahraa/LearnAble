
import 'package:flutter/material.dart';

import '../Models/subject.dart';
import '../Services/api_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/screen_shell.dart';

class AITutorScreen extends StatefulWidget {
  final Subject subject;
  final String lessonId;
  final String lessonTitle;

  const AITutorScreen({
    super.key,
    required this.subject,
    required this.lessonId,
    required this.lessonTitle,
  });

  @override
  State<AITutorScreen> createState() => _AITutorScreenState();
}

class _AITutorScreenState extends State<AITutorScreen> {
  final TextEditingController _controller =
  TextEditingController();

  final ScrollController _scrollController =
  ScrollController();

  final List<Map<String, dynamic>> _messages = [];

  String? _chatId;
  String? _error;

  bool _isSending = false;
  bool _isLoadingHistory = false;
  bool _hasReceivedToken = false;

  bool get _isBusy => _isSending || _isLoadingHistory;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // SCROLL MANAGEMENT
  // ============================================================

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
  }

  void _scrollDuringStreaming() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      _scrollController.jumpTo(
        _scrollController.position.maxScrollExtent,
      );
    });
  }

  // ============================================================
  // ERROR HANDLING
  // ============================================================

  String _errorMessage(Object error) {
    if (error is ApiException) {
      return error.message;
    }

    if (error is ChatStreamException) {
      return error.message;
    }

    return 'Something went wrong. Please try again.';
  }

  // ============================================================
  // REAL-TIME AI TUTOR STREAMING
  // ============================================================

  Future<void> _sendMessage() async {
    final question = _controller.text.trim();

    if (question.isEmpty || _isBusy) return;

    FocusScope.of(context).unfocus();

    final originalMessageCount = _messages.length;
    final answerBuffer = StringBuffer();

    setState(() {
      _isSending = true;
      _hasReceivedToken = false;
      _error = null;

      // Display the learner's question immediately.
      _messages.add({
        'role': 'user',
        'content': question,
      });

      _controller.clear();
    });

    _scrollDuringStreaming();

    try {
      await for (final event in ApiService.streamChatMessage(
        lessonId: widget.lessonId,
        question: question,
        chatId: _chatId,
      )) {
        if (!mounted) return;

        final type = event['type'];

        // Only follow the response if the learner is
        // already near the bottom of the conversation.
        final shouldScroll =
            !_scrollController.hasClients ||
                _scrollController.position.extentAfter < 100;

        if (type == 'token') {
          final token = event['token']?.toString() ?? '';

          if (token.isEmpty) continue;

          // Preserve spaces and punctuation between tokens.
          answerBuffer.write(token);

          setState(() {
            if (!_hasReceivedToken) {
              // First token: replace the thinking indicator
              // with a new assistant message.
              _hasReceivedToken = true;

              _messages.add({
                'role': 'assistant',
                'content': answerBuffer.toString(),
              });
            } else {
              // Update the same message bubble.
              _messages.last['content'] =
                  answerBuffer.toString();
            }
          });

          if (shouldScroll) {
            _scrollDuringStreaming();
          }
        } else if (type == 'done') {
          // Use the final answer returned by the backend.
          final answer =
              event['answer']?.toString() ??
                  answerBuffer.toString();

          setState(() {
            _chatId = event['chat_id']?.toString();

            if (_hasReceivedToken) {
              _messages.last['content'] = answer;
            } else {
              _messages.add({
                'role': 'assistant',
                'content': answer,
              });
            }

            _hasReceivedToken = false;
          });

          if (shouldScroll) {
            _scrollDuringStreaming();
          }
        }
      }

      // The stream has completed successfully.
      if (!mounted) return;

      setState(() {
        _isSending = false;
        _hasReceivedToken = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        // Remove the unsuccessful question and any
        // incomplete assistant response.
        _messages.removeRange(
          originalMessageCount,
          _messages.length,
        );

        // Restore the question so the learner can retry.
        _controller.text = question;

        _error = _errorMessage(e);
        _isSending = false;
        _hasReceivedToken = false;
      });

      _scrollToBottom();
    }
  }

  // ============================================================
  // NEW CONVERSATION
  // ============================================================

  void _newChat() {
    if (_isBusy) return;

    setState(() {
      _chatId = null;
      _messages.clear();
      _controller.clear();
      _error = null;
      _hasReceivedToken = false;
    });
  }

  // ============================================================
  // CONVERSATION HISTORY
  // ============================================================

  Future<void> _showHistory() async {
    if (_isBusy) return;

    setState(() {
      _isLoadingHistory = true;
      _error = null;
    });

    try {
      final chats = await ApiService.getLessonChats(
        widget.lessonId,
      );

      if (!mounted) return;

      final selectedChat = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) {
          return SafeArea(
            child: SizedBox(
              height:
              MediaQuery.sizeOf(sheetContext).height * 0.55,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.all(AppSpace.s16),
                    child: Text(
                      'Previous conversations',
                      style: AppText.heading.c(Fg.ink),
                    ),
                  ),

                  Expanded(
                    child: chats.isEmpty
                        ? const Center(
                      child: Text(
                        'No previous conversations yet.',
                      ),
                    )
                        : ListView.builder(
                      itemCount: chats.length,
                      itemBuilder: (_, index) {
                        final chat = chats[index];

                        final date = DateTime.tryParse(
                          chat['created_at']?.toString() ??
                              '',
                        )?.toLocal();

                        final dateText = date == null
                            ? 'Saved conversation'
                            : '${date.day}/${date.month}/${date.year} '
                            '${date.hour.toString().padLeft(2, '0')}:'
                            '${date.minute.toString().padLeft(2, '0')}';

                        return ListTile(
                          leading: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: widget.subject.accent,
                          ),

                          title: Text(
                            chat['title']?.toString() ??
                                'Conversation ${chats.length - index}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label.c(Fg.ink),
                          ),

                          subtitle: Text(
                            '$dateText · '
                                '${chat['message_count'] ?? 0} messages',
                          ),

                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                          ),

                          onTap: () {
                            Navigator.pop(
                              sheetContext,
                              chat['chat_id'].toString(),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (!mounted) return;

      if (selectedChat != null) {
        final messages = await ApiService.getChatMessages(
          selectedChat,
        );

        if (!mounted) return;

        setState(() {
          _chatId = selectedChat;

          _messages
            ..clear()
            ..addAll(messages);

          _controller.clear();
          _hasReceivedToken = false;
        });

        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _errorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingHistory = false;
        });
      }
    }
  }

  // ============================================================
  // MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Fg.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpace.s16,
                vertical: AppSpace.s8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppHeader(
                    title: 'Ask Lumi',
                    subtitle: widget.lessonTitle,
                  ),

                  SizedBox(height: AppSpace.s12),

                  _buildToolbar(),

                  SizedBox(height: AppSpace.s8),

                  const Divider(color: Fg.border),

                  Expanded(
                    child: ListView(
                      controller: _scrollController,
                      padding: EdgeInsets.symmetric(
                        vertical: AppSpace.s12,
                      ),
                      children: [
                        if (_messages.isEmpty && !_isSending) ...[
                          _buildWelcomeCard(),
                          SizedBox(height: AppSpace.s16),
                        ],

                        for (final message in _messages) ...[
                          _buildMessage(message),
                          SizedBox(height: AppSpace.s12),
                        ],

                        // Show the thinking indicator only
                        // before the first token arrives.
                        if (_isSending && !_hasReceivedToken) ...[
                          _buildThinkingCard(),
                          SizedBox(height: AppSpace.s12),
                        ],

                        if (_isLoadingHistory) ...[
                          const Center(
                            child: CircularProgressIndicator(
                              semanticsLabel:
                              'Loading conversation history',
                            ),
                          ),
                          SizedBox(height: AppSpace.s12),
                        ],

                        if (_error != null) ...[
                          _buildErrorCard(),
                          SizedBox(height: AppSpace.s12),
                        ],
                      ],
                    ),
                  ),

                  const Divider(color: Fg.border),

                  SizedBox(height: AppSpace.s8),

                  _buildInput(),

                  SizedBox(height: AppSpace.s8),

                  Text(
                    'Lumi answers using your lesson content. '
                        'AI can sometimes make mistakes.',
                    textAlign: TextAlign.center,
                    style: AppText.caption.c(Fg.muted),
                  ),

                  SizedBox(height: AppSpace.s8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TOOLBAR
  // ============================================================

  Widget _buildToolbar() {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AppSpace.s8,
      runSpacing: AppSpace.s8,
      children: [
        OutlinedButton.icon(
          onPressed: _isBusy ? null : _showHistory,
          icon: const Icon(Icons.history_rounded),
          label: const Text('History'),
        ),

        OutlinedButton.icon(
          onPressed: _isBusy ? null : _newChat,
          icon: const Icon(Icons.add_comment_outlined),
          label: const Text('New chat'),
        ),
      ],
    );
  }

  // ============================================================
  // LUMI ROBOT
  // ============================================================

  Widget _buildRobot({
    required double size,
    required double fallbackSize,
  }) {
    return Image.asset(
      'assets/pngs/lumi_robot.png',
      width: Sz.w(size),
      height: Sz.w(size),
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, error, stackTrace) {
        return LumiFace(size: Sz.w(fallbackSize));
      },
    );
  }

  // ============================================================
  // WELCOME CARD
  // ============================================================

  Widget _buildWelcomeCard() {
    return Container(
      padding: EdgeInsets.all(AppSpace.s16),
      decoration: BoxDecoration(
        color: widget.subject.bg,
        borderRadius: BorderRadius.circular(
          AppRadius.sheet,
        ),
        border: Border.all(
          color: widget.subject.accent.withValues(alpha: 0.20),
        ),
      ),
      child: Column(
        children: [
          _buildRobot(
            size: 160,
            fallbackSize: 100,
          ),

          SizedBox(height: AppSpace.s8),

          Text(
            'Hi, little explorer!',
            textAlign: TextAlign.center,
            style: AppText.titleLg.c(Fg.ink),
          ),

          SizedBox(height: AppSpace.s8),

          Text(
            "I'm Lumi, your learning buddy. "
                'Ask me anything about ${widget.lessonTitle}!',
            textAlign: TextAlign.center,
            style: AppText.body.c(Fg.ink),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CHAT MESSAGE BUBBLE
  // ============================================================

  Widget _buildMessage(Map<String, dynamic> message) {
    final isUser = message['role'] == 'user';
    final content = message['content']?.toString() ?? '';

    return Row(
      mainAxisAlignment: isUser
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isUser) ...[
          _buildRobot(
            size: 40,
            fallbackSize: 36,
          ),

          SizedBox(width: AppSpace.s8),
        ],

        Flexible(
          child: Container(
            padding: EdgeInsets.all(AppSpace.s14),
            decoration: BoxDecoration(
              color: isUser ? Fg.btn : Colors.white,
              borderRadius: BorderRadius.circular(
                AppRadius.card,
              ),
              border: Border.all(
                color: isUser ? Fg.btn : Fg.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isUser ? 'You' : 'Lumi',
                  style: AppText.captionBold.c(
                    isUser ? Colors.white : Fg.blue,
                  ),
                ),

                SizedBox(height: AppSpace.s6),

                SelectableText(
                  content,
                  style: TextStyle(
                    fontSize: Sz.sp(15),
                    height: 1.5,
                    color: isUser ? Colors.white : Fg.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // THINKING INDICATOR
  // ============================================================

  Widget _buildThinkingCard() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRobot(
          size: 40,
          fallbackSize: 36,
        ),

        SizedBox(width: AppSpace.s8),

        Expanded(
          child: Container(
            padding: EdgeInsets.all(AppSpace.s14),
            decoration: Fg.cardDeco(),
            child: Row(
              children: [
                SizedBox(
                  width: Sz.w(24),
                  height: Sz.w(24),
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Fg.btn,
                    semanticsLabel: 'Lumi is preparing an answer',
                  ),
                ),

                SizedBox(width: AppSpace.s12),

                Expanded(
                  child: Text(
                    'Lumi is thinking...\n'
                        'This may take a little while.',
                    style: AppText.body.c(Fg.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ERROR CARD
  // ============================================================

  Widget _buildErrorCard() {
    return Container(
      padding: EdgeInsets.all(AppSpace.s12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEEE),
        borderRadius: BorderRadius.circular(
          AppRadius.card,
        ),
      ),
      child: Text(
        _error!,
        style: AppText.body.c(
          const Color(0xFF9B2525),
        ),
      ),
    );
  }

  // ============================================================
  // QUESTION INPUT
  // ============================================================

  Widget _buildInput() {
    return Container(
      padding: EdgeInsets.all(AppSpace.s10),
      decoration: Fg.cardDeco(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: !_isBusy,
              minLines: 1,
              maxLines: 4,
              maxLength: 1000,
              style: AppText.body.c(Fg.ink),
              decoration: const InputDecoration(
                hintText: 'Ask Lumi a question...',
                border: InputBorder.none,
                counterText: '',
              ),
            ),
          ),

          SizedBox(width: AppSpace.s8),

          IconButton(
            tooltip: 'Send question',
            onPressed: _isBusy ? null : _sendMessage,
            style: IconButton.styleFrom(
              backgroundColor: Fg.btn,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Fg.border,
            ),
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}
