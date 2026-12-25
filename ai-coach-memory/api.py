from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import List
from memory_manager import AIContextMemoryManager
from models import UserProfileMemory

app = FastAPI(title="AI Coach Personalization & Memory Engine API")
manager = AIContextMemoryManager()

class ChatMessage(BaseModel):
    role: str # 'user' or 'assistant'
    content: str

class SessionPayload(BaseModel):
    user_id: str
    messages: List[ChatMessage]

class PromptRequest(BaseModel):
    user_id: str
    base_prompt: str

@app.get("/health")
def health_check():
    return {"status": "healthy"}

@app.get("/memory/{user_id}", response_model=UserProfileMemory)
def get_user_memory(user_id: str):
    """Retrieve the current long-term memory state for a user."""
    return manager.get_user_memory(user_id)

@app.post("/memory/consolidate", response_model=UserProfileMemory)
def consolidate_session(payload: SessionPayload):
    """
    Trigger memory consolidation after a coaching session completes.
    Processes conversation history and extracts new personalization factors.
    """
    try:
        formatted_messages = [{"role": msg.role, "content": msg.content} for msg in payload.messages]
        updated_memory = manager.consolidate_session_memory(payload.user_id, formatted_messages)
        return updated_memory
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/prompt/personalize")
def personalize_prompt(request: PromptRequest):
    """
    Generate a system instruction prompt containing injected long-term memory.
    Use this output to configure the LLM session before initiating chat.
    """
    try:
        injected_prompt = manager.generate_personalized_system_prompt(request.user_id, request.base_prompt)
        return {"personalized_system_prompt": injected_prompt}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
