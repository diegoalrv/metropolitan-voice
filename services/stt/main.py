from fastapi import FastAPI, UploadFile, File
from fastapi.responses import JSONResponse
import logging

app = FastAPI(title="STT Service", version="1.0.0")

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "service": "stt",
        "version": "1.0.0"
    }

@app.post("/transcribe")
async def transcribe(audio: UploadFile = File(...)):
    """Transcribe audio to text"""
    # TODO: Implementar Whisper
    return JSONResponse({
        "text": "placeholder transcription",
        "confidence": 0.95,
        "language": "es"
    })

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001)
