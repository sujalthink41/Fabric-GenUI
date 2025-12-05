from enum import Enum
from typing import List, Optional
from uuid import UUID
from datetime import datetime
from pydantic import BaseModel, Field

class Role(str, Enum):
    USER = "user"
    ASSISTANT = "assistant"

# User Schemas
class UserCreate(BaseModel):
    name: str = Field(description="The name of the user")
    email: str = Field(description="The email of the user")

class UserResponse(BaseModel):
    id: UUID
    name: str
    email: str
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True

# Conversation Schemas
class ConversationCreate(BaseModel):
    user_id: UUID = Field(description="The ID of the user")
    title: str = Field(description="The title of the conversation")

class ConversationResponse(BaseModel):
    id: UUID
    user_id: UUID
    title: str
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True

# Message Schemas
class MessageCreate(BaseModel):
    conversation_id: UUID = Field(description="The ID of the conversation")
    role: Role = Field(description="The role of the message")
    content: str = Field(description="The content of the message either user or assistant")

class MessageResponse(BaseModel):
    id: UUID
    conversation_id: UUID
    role: Role
    content: str
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True


class ProjectCreate(BaseModel):
    name: str = Field(description="The name of the project")
    description: str = Field(description="The description of the project")
    is_active: bool = Field(description="Whether the project is active or not", default=True)
    team_members: Optional[List[str]] = Field(description="The list of team members", default=[])

# Project Schemas
class ProjectResponse(ProjectCreate):
    id: UUID
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True