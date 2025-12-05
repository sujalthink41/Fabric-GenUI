from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from server.app.controller.chat import router as chat_router
from server.app.db.base import Base
from server.app.db.session import engine
import logging

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    datefmt='%Y-%m-%d %H:%M:%S'
)

app = FastAPI(title="Fabric", version="0.1.0")

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # relaxed for local development and Flutter web/devtools ports
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(chat_router)

@app.on_event("startup")
async def startup_event():
    Base.metadata.create_all(bind=engine)

@app.get("/")
async def health_check():
    return {"message": "Health check success"}
