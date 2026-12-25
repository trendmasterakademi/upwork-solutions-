from pydantic import BaseModel, Field
from typing import List, Optional

class UserFact(BaseModel):
    category: str = Field(..., description="Category of the fact (e.g., Goal, Preference, Habit, Emotion, Barrier)")
    fact: str = Field(..., description="The extracted fact or preference about the user")
    source_message: str = Field(..., description="Snippet of the user message this fact was extracted from")
    confidence: float = Field(..., description="Confidence score from 0.0 to 1.0 of the extraction accuracy")

class UserProfileMemory(BaseModel):
    user_id: str
    primary_goals: List[str] = Field(default_factory=list, description="Top-level goals the user wants to achieve")
    behavioral_profile: str = Field(..., description="A short synthesized summary of the user's behavioral patterns, mindset, and coaching needs")
    extracted_facts: List[UserFact] = Field(default_factory=list, description="Granular facts extracted dynamically from conversations")
