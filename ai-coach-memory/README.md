# AI Coach Memory & Personalization Engine (Prototype)

This folder contains a production-ready architectural blueprint for a **two-level memory engine** designed for personalized AI coaching platforms. It solves the issue of context window bloat and memory loss in LLM-assisted chat.

## The Architecture: Two-Level Memory

To deliver a true AI coach (rather than a simple chatbot), we segregate memory into two layers:

1. **Short-Term Memory (Session Context):**
   - Stores the active raw conversation history in a fast, key-value database (e.g., **Redis** or a PostgreSQL relational thread).
   
2. **Long-Term Memory (Dynamic Profile Facts):**
   - An asynchronous pipeline processes completed sessions.
   - Using **Structured Outputs (Pydantic / Instructor)**, we extract key facts, goals, barriers, and behavioral patterns from raw chat history.
   - These facts are stored in a structured database (PostgreSQL/pgvector) and injected back into the LLM's system instructions at the start of subsequent sessions, keeping the coach highly personalized and contextually aware without overloading token limits.

```
[User Chat] ──(Session Ended)──> [Async Background Worker]
                                           │
                                  (LLM Schema Extraction)
                                           │
                                           ▼
                               [Long-Term User Profile]
                                           │
                                (Injected on New Session)
                                           ▼
                                 [Personalized Prompt]
```

## Folder Structure

- `models.py`: Pydantic data schemas defining user profiles, behavior patterns, and granular facts.
- `memory_manager.py`: Core logic for memory consolidation, fact extraction, and system prompt injection.
- `api.py`: FastAPI endpoints for retrieving memory, triggering background consolidation, and generating personalized system prompts.

## Production Integration

### 1. Vector Search (Hybrid Memory)
For larger platforms, facts can be stored in **pgvector** and retrieved via similarity searches against the user's active query, injecting only the most semantically relevant facts into the prompt.

### 2. React Native / Mobile Integration
The mobile app queries `/prompt/personalize` before starting a chat session to configure the LLM, and calls `/memory/consolidate` when the session is closed by the user or times out.
