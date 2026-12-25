import os
from typing import List
from models import UserProfileMemory, UserFact

# In production, we use the `instructor` library to patch OpenAI/Anthropic client for structured outputs.
# Example:
# import instructor
# from anthropic import Anthropic
# client = instructor.from_anthropic(Anthropic())

class AIContextMemoryManager:
    def __init__(self):
        # Simulated database storage
        self.memory_db = {}

    def get_user_memory(self, user_id: str) -> UserProfileMemory:
        """Fetch memory profile from database or initialize a new one."""
        if user_id not in self.memory_db:
            self.memory_db[user_id] = UserProfileMemory(
                user_id=user_id,
                primary_goals=[],
                behavioral_profile="New user. Needs onboarding and goal alignment.",
                extracted_facts=[]
            )
        return self.memory_db[user_id]

    def consolidate_session_memory(self, user_id: str, new_messages: List[dict]) -> UserProfileMemory:
        """
        Consolidates new conversation turns into long-term memory.
        In production, this runs as an asynchronous background worker.
        """
        current_memory = self.get_user_memory(user_id)
        
        # 1. Format the conversation thread for LLM ingestion
        conversation_text = "\n".join([f"{msg['role']}: {msg['content']}" for msg in new_messages])
        
        # 2. In production, we call the LLM with structured output schema:
        # response = client.messages.create(
        #     model="claude-3-5-sonnet-20241022",
        #     max_tokens=1000,
        #     response_model=UserProfileMemory,
        #     messages=[
        #         {"role": "system", "content": "You are a memory consolidation agent. Your task is to update the user's memory profile based on the latest chat session. Merge new facts and summarize their behavioral patterns."},
        #         {"role": "user", "content": f"Current Memory:\n{current_memory.json()}\n\nNew Conversation:\n{conversation_text}"}
        #     ]
        # )
        
        # Simulated extraction for demonstration purposes:
        simulated_facts = [
            UserFact(
                category="Goal",
                fact="Wants to establish a consistent morning routine waking up at 6:00 AM",
                source_message="I really want to start waking up at 6am to get a head start on my day.",
                confidence=0.95
            ),
            UserFact(
                category="Barrier",
                fact="Struggles with late-night screen time preventing early sleep",
                source_message="I usually end up scrolling on my phone until midnight.",
                confidence=0.90
            )
        ]
        
        # Update current memory state
        current_memory.extracted_facts.extend(simulated_facts)
        current_memory.primary_goals = list(set(current_memory.primary_goals + ["Establish 6 AM Morning Routine"]))
        current_memory.behavioral_profile = "Highly motivated to establish habits, but struggles with evening boundaries and screen time mitigation."
        
        self.memory_db[user_id] = current_memory
        return current_memory

    def generate_personalized_system_prompt(self, user_id: str, base_system_instruction: str) -> str:
        """Injects long-term memory into the LLM system instructions to personalize the coaching session."""
        memory = self.get_user_memory(user_id)
        
        facts_summary = "\n".join([f"- [{fact.category}]: {fact.fact}" for fact in memory.extracted_facts])
        
        personalized_prompt = f"""
{base_system_instruction}

----- USER PROFILE & LONG-TERM MEMORY -----
Primary Goals: {', '.join(memory.primary_goals)}
Client Mindset/Profile: {memory.behavioral_profile}

Known Client Facts:
{facts_summary}
------------------------------------------
"""
        return personalized_prompt
