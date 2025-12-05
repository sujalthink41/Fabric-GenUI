import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';

class ChatApi {
  ChatApi({
    http.Client? client,
    this.baseUrl = ApiConfig.baseUrl,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<List<ConversationSummary>> fetchConversations(String userId) async {
    final res = await _client.get(_uri('/chat/conversations/$userId'));
    _throwIfError(res);
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((item) => ConversationSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final res = await _client.get(_uri('/chat/messages/$conversationId'));
    _throwIfError(res);
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String userId,
    required String message,
    String? conversationId,
  }) async {
    final res = await _client.post(
      _uri('/chat/send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'conversation_id': conversationId,
        'message': message,
      }),
    );
    _throwIfError(res);
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ChatMessage.fromJson(data);
  }


  void _throwIfError(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    throw Exception('API error ${res.statusCode}: ${res.body}');
  }
}
