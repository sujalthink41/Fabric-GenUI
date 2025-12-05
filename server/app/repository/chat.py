from typing import List, Optional
from uuid import UUID

from server.app.db.session import get_session
from server.app.models.chat import Conversation, Message
from server.app.schema.chat import ConversationCreate, ConversationResponse, MessageResponse, MessageCreate


class ChatRepository:
    def get_all_conversations(self, user_id: UUID) -> List[ConversationResponse]:
        with get_session() as session:
            conversations = session.query(Conversation).filter(
                Conversation.user_id == user_id
            ).order_by(Conversation.updated_at.desc()).all()
            return [ConversationResponse.model_validate(conv) for conv in conversations]

    def get_conversation(self, conversation_id: UUID) -> Optional[ConversationResponse]:
        with get_session() as session:
            conversation = session.query(Conversation).filter(
                Conversation.id == conversation_id
            ).first()
            return ConversationResponse.model_validate(conversation) if conversation else None

    def get_all_messages(self, conversation_id: UUID) -> List[MessageResponse]:
        with get_session() as session:
            messages = session.query(Message).filter(
                Message.conversation_id == conversation_id
            ).order_by(Message.created_at.asc()).all()
            return [MessageResponse.model_validate(msg) for msg in messages]

    def create_conversation(self, conversation: ConversationCreate) -> ConversationResponse:
        with get_session() as session:
            new_conv = Conversation(
                user_id=conversation.user_id,
                title=conversation.title
            )
            session.add(new_conv)
            session.commit()
            session.refresh(new_conv)
            return ConversationResponse.model_validate(new_conv)

    def create_message(self, message: MessageCreate) -> MessageResponse:
        with get_session() as session:
            new_msg = Message(
                conversation_id=message.conversation_id,
                role=message.role.value,
                content=message.content
            )
            session.add(new_msg)
            session.commit()
            session.refresh(new_msg)
            return MessageResponse.model_validate(new_msg)
