from typing import List, Optional
from uuid import UUID
from fastapi import APIRouter, Depends
from pydantic import BaseModel
from server.app.service.chat import ChatService
from server.app.schema.chat import ConversationResponse, MessageResponse

router = APIRouter(prefix="/chat", tags=["chat"])

class SendMessageRequest(BaseModel):
    user_id: UUID
    conversation_id: Optional[UUID] = None
    message: str

def get_chat_service():
    return ChatService()

# get all conversations for a user 
@router.get("/conversations/{user_id}", response_model=List[ConversationResponse])
def get_all_conversations(user_id: UUID, chat_service: ChatService = Depends(get_chat_service)):
    return chat_service.get_all_conversations(user_id)

# get all messages for a conversation by conversation id for a particular user 
@router.get("/messages/{conversation_id}", response_model=List[MessageResponse])
def get_all_messages(conversation_id: UUID, chat_service: ChatService = Depends(get_chat_service)):
    return chat_service.get_all_messages(conversation_id)

# send a message to the AI assistant
@router.post("/send", response_model=MessageResponse)
def send_message(request: SendMessageRequest, chat_service: ChatService = Depends(get_chat_service)):
    return chat_service.send_message(
        user_id=request.user_id,
        conversation_id=request.conversation_id,
        message=request.message
    )