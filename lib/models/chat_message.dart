import 'package:flutter/material.dart';
import 'dart:convert';
import 'genui_payload.dart';

enum MessageRole { user, assistant }

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.conversationId,
    this.genUi,
  });

  final String id;
  final String? conversationId;
  final MessageRole role;
  final String content;
  final DateTime timestamp;
  final GenUiPayload? genUi;

  bool get isUser => role == MessageRole.user;

  static List<ChatMessage> demoMessages() {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: '1',
        conversationId: 'demo',
        role: MessageRole.assistant,
        content: 'Hi! I\'m your AI companion. How can I help today?',
        timestamp: now.subtract(const Duration(minutes: 5)),
      ),
      ChatMessage(
        id: '2',
        conversationId: 'demo',
        role: MessageRole.user,
        content: 'Show me a modern chat UI in Flutter.',
        timestamp: now.subtract(const Duration(minutes: 4)),
      ),
      ChatMessage(
        id: '3',
        conversationId: 'demo',
        role: MessageRole.assistant,
        content:
            'Sure! You can use Material 3, custom gradients, and message bubbles with subtle shadows.',
        timestamp: now.subtract(const Duration(minutes: 3)),
      ),
    ];
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String?,
      role: (json['role'] as String) == 'assistant'
          ? MessageRole.assistant
          : MessageRole.user,
      content: json['content'] as String,
      timestamp: DateTime.parse(json['created_at'] as String),
      genUi: GenUiPayload.tryParseFromContent(json['content'] as String),
    );
  }

  ChatMessage copyWith({
    String? id,
    String? conversationId,
    MessageRole? role,
    String? content,
    DateTime? timestamp,
    GenUiPayload? genUi,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      genUi: genUi ?? this.genUi,
    );
  }
}
