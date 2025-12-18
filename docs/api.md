# API Reference

## STT Service

### POST /transcribe
Transcribe audio to text

**Request:**
```bash
curl -X POST http://localhost:8001/transcribe \
  -F "audio=@file.wav"
```

**Response:**
```json
{
  "text": "muestra la capa de congestión",
  "confidence": 0.95,
  "language": "es"
}
```

## Orchestrator

### POST /command/text
Process text command

**Request:**
```bash
curl -X POST http://localhost:8002/command/text \
  -H "Content-Type: application/json" \
  -d '{"text": "muestra capa 1", "session_id": "test"}'
```

**Response:**
```json
{
  "action": "set_layer_state",
  "result": {"success": true},
  "response_text": "He activado la capa 1"
}
```
