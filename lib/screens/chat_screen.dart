import 'package:flutter/material.dart';
import 'dart:convert';

import '../config/api_config.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/genui_payload.dart';
import '../services/chat_api.dart';
import '../theme/app_theme.dart';
import '../widgets/chat_input.dart';
import '../widgets/message_bubble.dart';
import '../widgets/genui_project_form.dart';
import '../widgets/project_carousel.dart';
import '../widgets/project_detail_card.dart';
import '../models/project.dart';

class ChatScreen extends StatefulWidget {
  ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();
  final ChatApi _api = ChatApi();

  List<ConversationSummary> _conversations = [];
  String? _activeConversationId;
  List<ChatMessage> _messages = [];

  bool _loadingConversations = true;
  bool _loadingMessages = false;
  bool _isThinking = false;
  bool _sending = false;
  bool _formSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadConversations() async {
    setState(() => _loadingConversations = true);
    try {
      final convs = await _api.fetchConversations(ApiConfig.userId);
      setState(() {
        _conversations = convs;
        _loadingConversations = false;
      });
      if (convs.isNotEmpty) {
        _selectConversation(convs.first.id);
      }
    } catch (e) {
      setState(() => _loadingConversations = false);
      _showError('Failed to load conversations: $e');
    }
  }

  Future<void> _selectConversation(String conversationId) async {
    Navigator.of(context).maybePop();
    setState(() {
      _activeConversationId = conversationId;
      _loadingMessages = true;
      _messages = [];
    });

    try {
      final msgs = await _api.fetchMessages(conversationId);
      setState(() {
        _messages = msgs.map(_decorateMessage).toList();
        _loadingMessages = false;
      });
      _scrollToBottom();
    } catch (e) {
      setState(() => _loadingMessages = false);
      _showError('Failed to load messages: $e');
    }
  }

  Future<void> _handleSend(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;

    final tempId = DateTime.now().millisecondsSinceEpoch.toString();
    final userMessage = ChatMessage(
      id: tempId,
      conversationId: _activeConversationId,
      role: MessageRole.user,
      content: trimmed,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages = [..._messages, userMessage];
      _isThinking = true;
      _sending = true;
    });
    _maybeInjectProjectForm(trimmed);
    _scrollToBottom();

    try {
      final reply = await _api.sendMessage(
        userId: ApiConfig.userId,
        conversationId: _activeConversationId,
        message: trimmed,
      );

      final decoratedReply = _decorateMessage(reply);
      setState(() {
        _activeConversationId = decoratedReply.conversationId ?? _activeConversationId;
        _messages = _messages
            .map((m) => m.id == tempId
                ? m.copyWith(conversationId: _activeConversationId)
                : m)
            .toList()
          ..add(decoratedReply);
        _isThinking = false;
        _sending = false;
        if (_activeConversationId != null) {
          _upsertConversation(_activeConversationId!, _titleFromMessage(trimmed));
        }
      });
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _isThinking = false;
        _sending = false;
      });
      _showError('Failed to send: $e');
    }
  }

  Future<void> _handleProjectFormSubmit({required String name, String? description}) async {
    final prompt = description == null
        ? 'Create a project named "$name"'
        : 'Create a project named "$name" with description "$description"';

    // Remove the form and show submitting state
    setState(() {
      _formSubmitting = true;
    });

    try {
      final reply = await _api.sendMessage(
        userId: ApiConfig.userId,
        conversationId: _activeConversationId,
        message: prompt,
      );

      final decoratedReply = _decorateMessage(reply);
      final updatedConversationId = decoratedReply.conversationId ?? _activeConversationId;

      setState(() {
        _activeConversationId = updatedConversationId;
        _messages = [
          ..._messages,
          ChatMessage(
            id: 'result-${DateTime.now().millisecondsSinceEpoch}',
            conversationId: _activeConversationId,
            role: MessageRole.assistant,
            content: '',
            timestamp: DateTime.now(),
            genUi: GenUiPayload(
              type: GenUiType.resultSuccess,
              title: 'Project created',
              description: 'Name: $name',
            ),
          ),
          // Carousel, if any, should be emitted by the backend/LLM as a separate message.
        ];
        _isThinking = false;
        _sending = false;
        _formSubmitting = false;
        if (_activeConversationId != null) {
          _upsertConversation(_activeConversationId!, _titleFromMessage(name));
        }
      });
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _messages = [
          ..._messages,
          ChatMessage(
            id: 'result-${DateTime.now().millisecondsSinceEpoch}',
            conversationId: _activeConversationId,
            role: MessageRole.assistant,
            content: 'Failed to create project: $e',
            timestamp: DateTime.now(),
            genUi: GenUiPayload(
              type: GenUiType.resultFailure,
              title: 'Project creation failed',
              description: e.toString(),
            ),
          ),
        ];
        _isThinking = false;
        _sending = false;
        _formSubmitting = false;
      });
      _scrollToBottom();
    }
  }

  void _upsertConversation(String conversationId, String title) {
    final existingIndex = _conversations.indexWhere((c) => c.id == conversationId);
    final now = DateTime.now();

    if (existingIndex == -1) {
      _conversations = [
        ConversationSummary(
          id: conversationId,
          title: title,
          createdAt: now,
          updatedAt: now,
        ),
        ..._conversations,
      ];
    } else {
      final updated = _conversations[existingIndex]
          .copyWith(title: _conversations[existingIndex].title.isEmpty ? title : null, updatedAt: now);
      _conversations = [
        updated,
        ..._conversations.where((c) => c.id != conversationId),
      ];
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _startNewChat() {
    Navigator.of(context).maybePop();
    setState(() {
      _activeConversationId = null;
      _messages = [];
      _isThinking = false;
    });
  }

  void _focusInput() {
    FocusScope.of(context).requestFocus(_inputFocusNode);
  }

  ChatMessage _decorateMessage(ChatMessage message) {
    final payload = message.genUi ?? GenUiPayload.tryParseFromContent(message.content);
    return message.copyWith(genUi: payload);
  }

  void _maybeInjectProjectForm(String userText) {
    final lower = userText.toLowerCase();
    final needsForm = lower.contains('create a project') || lower.contains('create project');
    if (!needsForm) return;

    final existingForm = _messages.any((m) => m.genUi?.type == GenUiType.createProjectForm);
    if (existingForm) return;

    final now = DateTime.now();
    final formMessage = ChatMessage(
      id: 'genui-${now.millisecondsSinceEpoch}',
      conversationId: _activeConversationId,
      role: MessageRole.assistant,
      content:
          '{"genui":{"type":"create_project_form","title":"Create project","description":"Enter project details"}}',
      timestamp: now,
      genUi: GenUiPayload(
        type: GenUiType.createProjectForm,
        title: 'Create project',
        description: 'Enter project details',
      ),
    );

    setState(() {
      _messages = [..._messages, formMessage];
      _formSubmitting = false;
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Astra',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Text(
              'ChatGPT-style assistant',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onBackground.withOpacity(0.7),
                  ),
            ),
          ],
        ),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    const CircleAvatar(child: Icon(Icons.bolt_rounded)),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Astra',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Text(
                          'Your conversations',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.6),
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (_loadingConversations)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: _conversations.length,
                    itemBuilder: (context, index) {
                      final thread = _conversations[index];
                      final isActive = thread.id == _activeConversationId;
                      return ListTile(
                        title: Text(thread.title),
                        subtitle: const SizedBox.shrink(),
                        leading: Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: isActive
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        selected: isActive,
                        onTap: () => _selectConversation(thread.id),
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('New chat'),
                  onPressed: _startNewChat,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.backgroundGradient(brightness),
        ),
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Expanded(
                child: _loadingMessages
                    ? const Center(child: CircularProgressIndicator())
                    : _messages.isEmpty
                        ? _EmptyState(onStart: _focusInput)
                        : ListView.separated(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        itemBuilder: (context, index) {
                          try {
                            final message = _messages[index];
                            final genUiType = message.genUi?.type;

                            if (genUiType == GenUiType.createProjectForm) {
                              return GenUiProjectForm(
                                isSubmitting: _formSubmitting,
                                onSubmit: ({required String name, String? description}) {
                                  _handleProjectFormSubmit(name: name, description: description);
                                },
                              );
                            }

                            if (genUiType == GenUiType.projectCarousel) {
                              final projectsData = message.genUi?.data?['projects'] as List?;
                              final projects = (projectsData ?? [])
                                  .map((e) => ProjectDetail.fromJson(Map<String, dynamic>.from(e)))
                                  .toList();
                              if (projects.isEmpty) {
                                return _ResultCard(
                                  success: false,
                                  title: 'No projects',
                                  description: 'No projects available to display.',
                                );
                              }
                              return ProjectCarousel(projects: projects);
                            }

                            if (genUiType == GenUiType.projectDetail) {
                              final projectData = message.genUi?.data?['project'];
                              if (projectData is Map) {
                                final project = ProjectDetail.fromJson(Map<String, dynamic>.from(projectData));
                                return ProjectDetailCard(project: project);
                              }
                              return _ResultCard(
                                success: false,
                                title: 'Project not found',
                                description: 'Unable to display project details.',
                              );
                            }

                            if (genUiType == GenUiType.resultSuccess ||
                                genUiType == GenUiType.resultFailure) {
                              final success = genUiType == GenUiType.resultSuccess;
                              return _ResultCard(
                                success: success,
                                title: message.genUi?.title ??
                                    (success ? 'Project created' : 'Failed to create project'),
                                description: message.genUi?.description ?? message.content,
                              );
                            }

                            return MessageBubble(message: message);
                          } catch (e) {
                            return _ResultCard(
                              success: false,
                              title: 'Render error',
                              description: e.toString(),
                            );
                          }
                        },
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemCount: _messages.length,
                          ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _isThinking
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _TypingIndicator(color: colorScheme.primary),
                      )
                    : const SizedBox.shrink(),
              ),
              ChatInput(onSend: _handleSend, focusNode: _inputFocusNode),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: _Dot(
              delay: Duration(milliseconds: i * 120),
              color: color,
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatefulWidget {
  const _Dot({required this.delay, required this.color});

  final Duration delay;
  final Color color;

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _animation = Tween<double>(begin: 0.2, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withOpacity(0.4),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.edit_rounded,
                color: colorScheme.primary,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Start a new conversation',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Say hello to Astra and begin typing to start a fresh chat.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.7),
                    height: 1.4,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: onStart,
              child: const Text('Start typing'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.success, required this.title, required this.description});

  final bool success;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bg = success ? colorScheme.primary.withOpacity(0.12) : colorScheme.error.withOpacity(0.12);
    final iconColor = success ? colorScheme.primary : colorScheme.error;
    final icon = success ? Icons.check_circle_rounded : Icons.error_rounded;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface.withOpacity(0.75),
                          height: 1.4,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _titleFromMessage(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 'New chat';
  if (trimmed.length <= 30) return trimmed;
  return '${trimmed.substring(0, 30)}...';
}
