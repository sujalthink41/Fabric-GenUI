import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'catalog.dart';

void main() {
  configureGenUiLogging(level: Level.INFO);
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Astra Chat',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final GenUiManager _genUiManager;
  final TextEditingController _textController = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  // Unified list to maintain chronological order of messages and widgets
  final List<_ChatItem> _chatItems = [];
  final ScrollController _scrollController = ScrollController();

  static const String backendUrl = 'http://localhost:8000';
  static const String userId = '6ec4d728-3ee1-4945-bdef-fd4451eeb525';
  String? _conversationId;

  // Conversation management
  List<_Conversation> _conversations = [];
  bool _isLoadingConversations = false;

  @override
  void initState() {
    super.initState();
    _genUiManager = GenUiManager(catalog: appCatalog);
    debugPrint('📚 Catalog initialized with ${appCatalog.items.length} items:');
    for (final item in appCatalog.items) {
      debugPrint('   • ${item.name}');
    }
    // Load conversations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadConversations();
      }
    });
  }

  Future<void> _loadConversations() async {
    setState(() {
      _isLoadingConversations = true;
    });

    try {
      final url = Uri.parse('$backendUrl/chat/conversations/$userId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _conversations = data
              .map((conv) => _Conversation.fromJson(conv))
              .toList();
          _isLoadingConversations = false;
        });
      } else {
        setState(() {
          _isLoadingConversations = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading conversations: $e');
      setState(() {
        _isLoadingConversations = false;
      });
    }
  }

  Future<void> _loadConversationMessages(String conversationId) async {
    setState(() {
      _chatItems.clear();
      _conversationId = conversationId;
    });

    try {
      final url = Uri.parse('$backendUrl/chat/messages/$conversationId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> messages = jsonDecode(response.body);
        final List<_ChatItem> loadedItems = [];

        for (final msgData in messages) {
          final message = _Message.fromJson(msgData);
          if (message.role == 'user') {
            loadedItems.add(
              _ChatItem.message(
                _UserChatMessage(text: 'You: ${message.content}'),
              ),
            );
          } else {
            // Try to parse AI response - could be text or widget
            final content = message.content;
            if (content.isEmpty) continue;
            final trimmedContent = content.trim();
            final looksLikeJson =
                trimmedContent.startsWith('{') ||
                trimmedContent.startsWith('[') ||
                trimmedContent.contains('{"genui"');

            if (looksLikeJson) {
              // Try to create widget from JSON
              try {
                String cleanedContent = trimmedContent;
                if (cleanedContent.startsWith('```json')) {
                  cleanedContent = cleanedContent.substring(7);
                } else if (cleanedContent.startsWith('```')) {
                  cleanedContent = cleanedContent.substring(3);
                }
                if (cleanedContent.endsWith('```')) {
                  cleanedContent = cleanedContent.substring(
                    0,
                    cleanedContent.length - 3,
                  );
                }
                cleanedContent = cleanedContent.trim();

                if (!cleanedContent.startsWith('{')) {
                  final jsonStart = cleanedContent.indexOf('{');
                  if (jsonStart != -1) {
                    int braceCount = 0;
                    int jsonEnd = jsonStart;
                    for (int i = jsonStart; i < cleanedContent.length; i++) {
                      if (cleanedContent[i] == '{') braceCount++;
                      if (cleanedContent[i] == '}') braceCount--;
                      if (braceCount == 0) {
                        jsonEnd = i + 1;
                        break;
                      }
                    }
                    if (jsonEnd > jsonStart) {
                      cleanedContent = cleanedContent.substring(
                        jsonStart,
                        jsonEnd,
                      );
                    }
                  }
                }

                final jsonData =
                    jsonDecode(cleanedContent) as Map<String, dynamic>;
                if (jsonData.containsKey('genui')) {
                  final genuiData = jsonData['genui'] as Map<String, dynamic>;
                  final type = genuiData['type'] as String?;
                  final data = genuiData['data'] as Map<String, dynamic>?;

                  if (type == 'project_carousel' &&
                      data != null &&
                      data.containsKey('projects')) {
                    final surfaceId = '${conversationId}_${message.id}';
                    final uiDef = UiDefinition(
                      surfaceId: surfaceId,
                      components: {
                        'ProjectList': Component(
                          id: 'ProjectList',
                          componentProperties: {
                            'ProjectList': {'projects': data['projects']},
                          },
                        ),
                      },
                      rootComponentId: 'ProjectList',
                    );
                    _genUiManager.surfaces[surfaceId] = ValueNotifier(uiDef);
                    loadedItems.add(_ChatItem.surface(surfaceId));
                    continue;
                  } else if (type == 'project_detail' &&
                      data != null &&
                      data.containsKey('project')) {
                    final surfaceId = '${conversationId}_${message.id}';
                    final uiDef = UiDefinition(
                      surfaceId: surfaceId,
                      components: {
                        'ProjectDetail': Component(
                          id: 'ProjectDetail',
                          componentProperties: {
                            'ProjectDetail': {'project': data['project']},
                          },
                        ),
                      },
                      rootComponentId: 'ProjectDetail',
                    );
                    _genUiManager.surfaces[surfaceId] = ValueNotifier(uiDef);
                    loadedItems.add(_ChatItem.surface(surfaceId));
                    continue;
                  }
                }
              } catch (e) {
                // Fall through to text message
              }
            }

            // Show as text message
            loadedItems.add(_ChatItem.message(_AiChatMessage(text: content)));
          }
        }

        setState(() {
          _chatItems.addAll(loadedItems);
        });
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('Error loading messages: $e');
    }
  }

  void _startNewConversation() {
    setState(() {
      _conversationId = null;
      _chatItems.clear();
    });
    _scaffoldKey.currentState?.closeDrawer();
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    // Add user message to chat
    setState(() {
      _chatItems.add(_ChatItem.message(_UserChatMessage(text: 'You: $text')));
    });
    _textController.clear();
    _scrollToBottom();

    try {
      // Call backend /chat/send endpoint
      final requestBody = {
        'user_id': userId,
        if (_conversationId != null) 'conversation_id': _conversationId,
        'message': text,
      };

      final url = Uri.parse('$backendUrl/chat/send');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode != 200) {
        throw Exception('Backend error: ${response.statusCode}');
      }

      // Parse response
      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      final content = responseData['content'] as String? ?? '';
      final conversationId = responseData['conversation_id'] as String?;

      if (conversationId != null) {
        _conversationId = conversationId;
      }

      // Only try to parse as JSON if content looks like JSON
      // Check if it starts with { or [ (JSON indicators)
      final trimmedContent = content.trim();
      final looksLikeJson =
          trimmedContent.startsWith('{') ||
          trimmedContent.startsWith('[') ||
          trimmedContent.contains('{"genui"');

      if (!looksLikeJson) {
        // Plain text response, show as text
        setState(() {
          _chatItems.add(_ChatItem.message(_AiChatMessage(text: content)));
        });
        _scrollToBottom();
        return;
      }

      // Try to parse as JSON (GenUI widget data)
      try {
        // Clean content - remove markdown code blocks if present
        String cleanedContent = trimmedContent;
        if (cleanedContent.startsWith('```json')) {
          cleanedContent = cleanedContent.substring(7);
        } else if (cleanedContent.startsWith('```')) {
          cleanedContent = cleanedContent.substring(3);
        }
        if (cleanedContent.endsWith('```')) {
          cleanedContent = cleanedContent.substring(
            0,
            cleanedContent.length - 3,
          );
        }
        cleanedContent = cleanedContent.trim();

        // Try to extract JSON if it's embedded in text
        // Look for JSON object pattern - find the first { and matching }
        if (!cleanedContent.startsWith('{')) {
          final jsonStart = cleanedContent.indexOf('{');
          if (jsonStart != -1) {
            // Find matching closing brace
            int braceCount = 0;
            int jsonEnd = jsonStart;
            for (int i = jsonStart; i < cleanedContent.length; i++) {
              if (cleanedContent[i] == '{') braceCount++;
              if (cleanedContent[i] == '}') braceCount--;
              if (braceCount == 0) {
                jsonEnd = i + 1;
                break;
              }
            }
            if (jsonEnd > jsonStart) {
              cleanedContent = cleanedContent.substring(jsonStart, jsonEnd);
            }
          }
        }

        debugPrint(
          '🔍 Attempting to parse JSON: ${cleanedContent.substring(0, cleanedContent.length > 200 ? 200 : cleanedContent.length)}...',
        );

        final jsonData = jsonDecode(cleanedContent) as Map<String, dynamic>;

        debugPrint('✅ JSON parsed successfully');
        debugPrint('📦 JSON keys: ${jsonData.keys.toList()}');

        // Check if it's GenUI format: {"genui": {"type": "project_carousel", "data": {...}}}
        if (jsonData.containsKey('genui')) {
          final genuiData = jsonData['genui'] as Map<String, dynamic>;
          final type = genuiData['type'] as String?;
          final data = genuiData['data'] as Map<String, dynamic>?;

          debugPrint('🎯 GenUI type: $type');
          debugPrint('📊 Data keys: ${data?.keys.toList()}');

          // Handle project_carousel (list of projects)
          if (type == 'project_carousel' &&
              data != null &&
              data.containsKey('projects')) {
            debugPrint(
              '✅ Creating ProjectList widget with ${(data['projects'] as List).length} projects',
            );

            final surfaceId = DateTime.now().millisecondsSinceEpoch.toString();

            final uiDef = UiDefinition(
              surfaceId: surfaceId,
              components: {
                'ProjectList': Component(
                  id: 'ProjectList',
                  componentProperties: {
                    'ProjectList': {'projects': data['projects']},
                  },
                ),
              },
              rootComponentId: 'ProjectList',
            );

            _genUiManager.surfaces[surfaceId] = ValueNotifier(uiDef);

            setState(() {
              _chatItems.add(_ChatItem.surface(surfaceId));
            });
            _scrollToBottom();
            debugPrint('✅ Widget created and registered');
            // Reload conversations to update list
            _loadConversations();
            return;
          }

          // Handle project_detail (single project)
          if (type == 'project_detail' &&
              data != null &&
              data.containsKey('project')) {
            debugPrint('✅ Creating ProjectDetail widget');

            final surfaceId = DateTime.now().millisecondsSinceEpoch.toString();

            final uiDef = UiDefinition(
              surfaceId: surfaceId,
              components: {
                'ProjectDetail': Component(
                  id: 'ProjectDetail',
                  componentProperties: {
                    'ProjectDetail': {'project': data['project']},
                  },
                ),
              },
              rootComponentId: 'ProjectDetail',
            );

            _genUiManager.surfaces[surfaceId] = ValueNotifier(uiDef);

            setState(() {
              _chatItems.add(_ChatItem.surface(surfaceId));
            });
            _scrollToBottom();
            debugPrint('✅ ProjectDetail widget created and registered');
            // Reload conversations to update list
            _loadConversations();
            return;
          }

          debugPrint(
            '❌ GenUI format check failed: type=$type, hasData=${data != null}',
          );
        } else {
          debugPrint('❌ No "genui" key found in JSON');
        }
      } catch (e, stackTrace) {
        // Not JSON or not GenUI format, show as text
        debugPrint('❌ JSON parsing failed: $e');
        debugPrint('Stack trace: $stackTrace');
      }

      // Show as plain text response
      setState(() {
        _chatItems.add(_ChatItem.message(_AiChatMessage(text: content)));
      });
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _chatItems.add(_ChatItem.message(_AiChatMessage(text: 'Error: $e')));
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text('Astra Chat'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      drawer: _buildDrawer(),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(8.0),
              itemCount: _chatItems.length,
              itemBuilder: (context, index) {
                final item = _chatItems[index];

                if (item.isMessage) {
                  // Show text message
                  final message = item.message!;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Align(
                      alignment: message is _UserChatMessage
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: message is _UserChatMessage
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          message.text,
                          style: TextStyle(
                            color: message is _UserChatMessage
                                ? Colors.white
                                : null,
                          ),
                        ),
                      ),
                    ),
                  );
                } else {
                  // Show GenUI surface
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: GenUiSurface(
                      host: _genUiManager,
                      surfaceId: item.surfaceId!,
                    ),
                  );
                }
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      decoration: const InputDecoration(
                        hintText: 'Type your message...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      onSubmitted: _sendMessage,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: () => _sendMessage(_textController.text),
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Simple chat message classes
abstract class ChatMessage {
  final String text;
  ChatMessage(this.text);
}

class _UserChatMessage extends ChatMessage {
  _UserChatMessage({required String text}) : super(text);
}

class _AiChatMessage extends ChatMessage {
  _AiChatMessage({required String text}) : super(text);
}

// Unified chat item that can be either a message or a surface
class _ChatItem {
  final ChatMessage? message;
  final String? surfaceId;

  _ChatItem._({this.message, this.surfaceId})
    : assert((message == null) != (surfaceId == null));

  factory _ChatItem.message(ChatMessage msg) => _ChatItem._(message: msg);
  factory _ChatItem.surface(String id) => _ChatItem._(surfaceId: id);

  bool get isMessage => message != null;
  bool get isSurface => surfaceId != null;
}

// Conversation model
class _Conversation {
  final String id;
  final String title;
  final String createdAt;

  _Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
  });

  factory _Conversation.fromJson(Map<String, dynamic> json) {
    return _Conversation(
      id: json['id'] as String,
      title: json['title'] as String,
      createdAt: json['created_at'] as String,
    );
  }
}

// Message model
class _Message {
  final String id;
  final String role;
  final String content;
  final String createdAt;

  _Message({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  factory _Message.fromJson(Map<String, dynamic> json) {
    return _Message(
      id: json['id'] as String,
      role: json['role'] as String,
      content: json['content'] as String,
      createdAt: json['created_at'] as String,
    );
  }
}

// Drawer widget
extension _ChatScreenDrawer on _ChatScreenState {
  Widget _buildDrawer() {
    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Conversations',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Your chat history',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('New Conversation'),
            onTap: _startNewConversation,
          ),
          const Divider(),
          Expanded(
            child: _isLoadingConversations
                ? const Center(child: CircularProgressIndicator())
                : (_conversations.isEmpty || _conversations.length == 0)
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('No conversations yet'),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadConversations,
                    child: ListView.builder(
                      itemCount: _conversations.length,
                      itemBuilder: (context, index) {
                        final conv = _conversations[index];
                        final isSelected = _conversationId == conv.id;
                        return ListTile(
                          selected: isSelected,
                          leading: const Icon(Icons.chat_bubble_outline),
                          title: Text(
                            conv.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            _formatDate(conv.createdAt),
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: () {
                            _loadConversationMessages(conv.id);
                            _scaffoldKey.currentState?.closeDrawer();
                          },
                          trailing: isSelected
                              ? const Icon(Icons.check, color: Colors.blue)
                              : null,
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        return 'Today';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} days ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateString;
    }
  }
}
