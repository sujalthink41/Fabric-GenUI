from typing import List, Optional
from uuid import UUID
from server.app.repository.chat import ChatRepository
from server.app.service.gemini_service import GeminiService
from server.app.schema.chat import ConversationCreate, ConversationResponse, MessageResponse, MessageCreate, Role

class ChatService:
    def __init__(self):
        self.chat_repository = ChatRepository()
        self.gemini_service = GeminiService()

    def get_all_conversations(self, user_id: UUID) -> List[ConversationResponse]:
        return self.chat_repository.get_all_conversations(user_id)

    def get_all_messages(self, conversation_id: UUID) -> List[MessageResponse]:
        return self.chat_repository.get_all_messages(conversation_id)

    def send_message(self, user_id: UUID, conversation_id: Optional[UUID], message: str) -> MessageResponse:
        # Get or create conversation
        if conversation_id:
            conversation = self.chat_repository.get_conversation(conversation_id)
            if not conversation:
                raise ValueError("Conversation not found")
            # Get last 10 messages for context (before adding new message)
            all_messages = self.chat_repository.get_all_messages(conversation_id)
            context_messages = all_messages[-10:] if len(all_messages) > 0 else []
        else:
            # Create new conversation with first message as title
            title = message[:50] + "..." if len(message) > 50 else message
            conversation = self.chat_repository.create_conversation(
                ConversationCreate(user_id=user_id, title=title)
            )
            conversation_id = conversation.id
            context_messages = []  # New conversation, no context

        # Save user message
        user_msg = self.chat_repository.create_message(
            MessageCreate(
                conversation_id=conversation_id,
                role=Role.USER,
                content=message
            )
        )

        # Determine if this is a new chat
        is_new_chat = len(context_messages) == 0
        
        # Format messages for Gemini
        formatted_messages = []
        if not is_new_chat:
            # Add context messages (last 10)
            for msg in context_messages:
                # Map "assistant" to "model" for Gemini API
                role = "model" if msg.role.value == "assistant" else msg.role.value
                formatted_messages.append({
                    "role": role,
                    "parts": [msg.content]
                })
        
        # Add current user message
        formatted_messages.append({
            "role": "user",
            "parts": [message]
        })

        # Get AI response (pass is_new_chat flag)
        ai_response = self.gemini_service.generate_response(formatted_messages, is_new_chat=is_new_chat)

        # Save AI message
        ai_msg = self.chat_repository.create_message(
            MessageCreate(
                conversation_id=conversation_id,
                role=Role.ASSISTANT,
                content=ai_response
            )
        )

        return ai_msg