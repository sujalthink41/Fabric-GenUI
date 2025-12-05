from pathlib import Path
from pydantic import Field
from pydantic_settings import BaseSettings
import os

# DATABASE_URL: str = os.getenv("DATABASE_URL") 
# GEMINI_API_KEY: str = os.getenv("GEMINI_API_KEY")

env_path = Path(__file__).parent.parent.parent / ".env"

class Settings(BaseSettings):

    DATABASE_URL: str
    GEMINI_API_KEY: str

    class Config:
        env_file = env_path
        extra = "ignore"

def get_settings() -> Settings:
    return Settings()

settings = get_settings()
