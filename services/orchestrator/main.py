from fastapi import FastAPI
from fastapi.responses import JSONResponse
import logging

app = FastAPI(title="Orchestrator Service", version="1.0.0")

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "service": "orchestrator",
        "version": "1.0.0",
        "dependencies": {
            "stt": "unknown",
            "llm": "unknown",
            "mcp": "unknown"
        }
    }

@app.post("/command/text")
async def command_text(request: dict):
    """Process text command"""
    # TODO: Implementar routing
    return JSONResponse({
        "action": "placeholder",
        "result": {"success": True},
        "response_text": "Comando recibido"
    })

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8002)
