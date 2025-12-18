"""Common schemas for the entire system"""
from pydantic import BaseModel
from typing import Optional, Dict, Any, List

class ToolCall(BaseModel):
    """LLM tool call schema"""
    tool: str
    args: Dict[str, Any]

class CommandResponse(BaseModel):
    """Response from command execution"""
    action: str
    result: Dict[str, Any]
    response_text: str

class SessionContext(BaseModel):
    """User session context"""
    session_id: str
    active_layers: List[int]
    bbox: Optional[Dict[str, float]]
    last_action: Optional[str]
