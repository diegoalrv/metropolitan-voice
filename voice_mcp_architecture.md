# Arquitectura Voice/MCP - Servicios Separados

## 🏗️ Resumen de Arquitectura

```
┌─────────────────────────────────────────────────────────────────┐
│                    NUEVOS SERVICIOS                              │
│                                                                  │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │  STT Service │    │ Orchestrator │    │  LLM Service │     │
│  │  (Whisper)   │───▶│   (Router)   │◀───│ (Llama 3.2B) │     │
│  └──────────────┘    └───────┬──────┘    └──────────────┘     │
│                              │                                   │
│                              ↓                                   │
│                      ┌──────────────┐                           │
│                      │  MCP Server  │                           │
│                      │   (Tools)    │                           │
│                      └───────┬──────┘                           │
└──────────────────────────────┼───────────────────────────────────┘
                               │ WebSocket Client
                               ↓
┌─────────────────────────────────────────────────────────────────┐
│              BACKEND EXISTENTE (sin modificar)                   │
│                                                                  │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │   Django     │    │    Redis     │    │  PostgreSQL  │     │
│  │  (Backend)   │◀───│  (Channels)  │    │   (Data)     │     │
│  └──────┬───────┘    └──────────────┘    └──────────────┘     │
│         │                                                        │
│         └───────────────────┐                                   │
│                             ↓                                   │
│                      ┌──────────────┐                           │
│                      │   Frontend   │                           │
│                      │  (React/Vue) │                           │
│                      └──────────────┘                           │
└─────────────────────────────────────────────────────────────────┘
```

---

## 📦 Servicios Nuevos

### 1. **STT Service** (Speech-to-Text)
**Propósito:** Convertir audio a texto usando Whisper

**Tecnología:** 
- Python + FastAPI
- OpenAI Whisper (modelo medium o large)
- Audio chunking para tiempo real

**Puerto:** `8001`

**API:**
```
POST /transcribe
  - Input: audio file (wav/mp3/webm)
  - Output: {"text": "...", "confidence": 0.95, "language": "es"}

POST /transcribe/stream
  - Input: streaming audio chunks
  - Output: Server-Sent Events con transcripciones parciales
```

---

### 2. **LLM Service** (Llama 3.2 3B)
**Propósito:** Servicio de inferencia para routing de comandos

**Tecnología:**
- Ollama (recomendado por facilidad)
- O vLLM para más rendimiento
- O llama.cpp para máxima ligereza

**Puerto:** `11434` (Ollama default)

**API:**
```
POST /api/generate
  - Input: {"model": "llama3.2:3b", "prompt": "...", "format": "json"}
  - Output: {"response": "{\"tool\": \"...\", \"args\": {...}}"}
```

---

### 3. **Orchestrator Service** (Cerebro)
**Propósito:** Coordinar STT → LLM → MCP → Response

**Tecnología:**
- Python + FastAPI
- MCP Client
- Session management (Redis opcional)

**Puerto:** `8002`

**API:**
```
POST /command/voice
  - Input: audio file
  - Output: {"action": "...", "result": {...}, "response_text": "..."}

POST /command/text
  - Input: {"text": "muestra congestión", "session_id": "..."}
  - Output: {"action": "...", "result": {...}, "response_text": "..."}

GET /session/{session_id}/context
  - Output: {"active_layers": [...], "bbox": {...}, "last_action": "..."}
```

---

### 4. **MCP Server** (Tools)
**Propósito:** Exponer herramientas que se comunican con el backend

**Tecnología:**
- Python + MCP SDK
- WebSocket client para comunicación con backend

**Puerto:** `8003` (si usas HTTP transport) o stdio

**Tools:**
```python
# Layer Control
- list_layers()
- set_layer_state(layer_id, is_on)
- set_layer_colormap(layer_id, min, max, name)

# Time Control
- set_time_state(time, playing, duration, looping)
- ask_time_state()

# Selection
- set_selection_state(selected_layer_id, parent_layer_id)

# Context
- get_current_context()
- get_layer_info(layer_id)

# Analysis (futuro)
- query_layer_data(layer_id, bbox, filter)
- compute_indicator(indicator_id, params)
```

---

## 🗂️ Estructura de Proyecto

```
voice-mcp-system/
├── docker-compose.yml
├── .env.example
├── README.md
│
├── services/
│   ├── stt/
│   │   ├── Dockerfile
│   │   ├── requirements.txt
│   │   ├── main.py
│   │   ├── whisper_service.py
│   │   └── config.py
│   │
│   ├── llm/
│   │   ├── Dockerfile
│   │   ├── Modelfile              # Ollama model config
│   │   └── README.md
│   │
│   ├── orchestrator/
│   │   ├── Dockerfile
│   │   ├── requirements.txt
│   │   ├── main.py
│   │   ├── router.py              # LLM routing logic
│   │   ├── session_manager.py     # Session state
│   │   ├── mcp_client.py          # MCP client wrapper
│   │   ├── validators.py          # Pydantic schemas
│   │   └── prompts/
│   │       └── router_prompt.txt
│   │
│   ├── mcp-server/
│   │   ├── Dockerfile
│   │   ├── requirements.txt
│   │   ├── server.py              # MCP server definition
│   │   ├── ws_client.py           # WebSocket client to backend
│   │   ├── tools/
│   │   │   ├── __init__.py
│   │   │   ├── layers.py
│   │   │   ├── time.py
│   │   │   ├── selection.py
│   │   │   └── context.py
│   │   └── schemas.py
│   │
│   └── gateway/                    # Opcional: API Gateway
│       ├── Dockerfile
│       ├── nginx.conf
│       └── README.md
│
├── shared/
│   ├── __init__.py
│   ├── schemas.py                  # Schemas compartidos
│   ├── config.py                   # Config compartida
│   └── utils.py
│
└── tests/
    ├── test_stt.py
    ├── test_orchestrator.py
    └── test_mcp_tools.py
```

---

## 🐳 Docker Compose

```yaml
version: '3.8'

services:
  # ============= NUEVOS SERVICIOS =============
  
  stt:
    build: ./services/stt
    container_name: voice-stt
    ports:
      - "8001:8001"
    environment:
      - WHISPER_MODEL=medium
      - DEVICE=cpu  # o cuda si tienes GPU
    volumes:
      - ./models/whisper:/models
    networks:
      - voice-network
    restart: unless-stopped

  llm:
    image: ollama/ollama:latest
    container_name: voice-llm
    ports:
      - "11434:11434"
    volumes:
      - ./models/ollama:/root/.ollama
    environment:
      - OLLAMA_HOST=0.0.0.0
    networks:
      - voice-network
    restart: unless-stopped
    # Si tienes GPU:
    # deploy:
    #   resources:
    #     reservations:
    #       devices:
    #         - driver: nvidia
    #           count: 1
    #           capabilities: [gpu]

  orchestrator:
    build: ./services/orchestrator
    container_name: voice-orchestrator
    ports:
      - "8002:8002"
    environment:
      - STT_SERVICE_URL=http://stt:8001
      - LLM_SERVICE_URL=http://llm:11434
      - MCP_SERVER_URL=http://mcp-server:8003
      - BACKEND_WS_URL=ws://backend:8000/ws/room/voice_control/?role=controller
      - LOG_LEVEL=INFO
    depends_on:
      - stt
      - llm
      - mcp-server
    networks:
      - voice-network
      - backend-network  # Para comunicarse con backend existente
    restart: unless-stopped

  mcp-server:
    build: ./services/mcp-server
    container_name: voice-mcp-server
    ports:
      - "8003:8003"
    environment:
      - BACKEND_WS_URL=ws://backend:8000/ws/room/voice_control/?role=controller
      - BACKEND_API_URL=http://backend:8000/api
      - LOG_LEVEL=INFO
    networks:
      - voice-network
      - backend-network
    restart: unless-stopped

  # Opcional: API Gateway (nginx)
  gateway:
    build: ./services/gateway
    container_name: voice-gateway
    ports:
      - "8000:80"
    depends_on:
      - orchestrator
      - stt
    networks:
      - voice-network
    restart: unless-stopped

networks:
  voice-network:
    driver: bridge
  backend-network:
    external: true  # Asume que tu backend ya tiene una red llamada backend-network
    # Si no, cambiar a:
    # name: tu_proyecto_default
```

---

## 🔗 Comunicación Entre Servicios

### 1. **Audio → STT**
```
Cliente → POST /transcribe → STT Service
```
- Formato: multipart/form-data con archivo audio
- Response: JSON con texto transcrito

### 2. **STT → Orchestrator**
```
Internal: Orchestrator llama a STT
```
- El Orchestrator recibe audio del cliente
- Hace request interno a STT service

### 3. **Orchestrator → LLM**
```
Orchestrator → POST /api/generate → Ollama
```
- Envía prompt con contexto
- Recibe JSON con tool call

### 4. **Orchestrator → MCP Server**
```
Orchestrator ↔ MCP Server (MCP Protocol)
```
- Puede ser stdio o HTTP
- Recomendado: HTTP con Server-Sent Events

### 5. **MCP Server → Backend Django**
```
MCP Server → WebSocket Client → Django Backend
```
- Usa el cliente del notebook que ya creamos
- Se conecta como un cliente más al room
- Envía comandos y recibe broadcasts

---

## ⚙️ Variables de Entorno

```bash
# .env
# ===========================================
# STT Service
# ===========================================
WHISPER_MODEL=medium  # tiny, base, small, medium, large
DEVICE=cpu            # cpu o cuda
STT_PORT=8001

# ===========================================
# LLM Service
# ===========================================
OLLAMA_MODEL=llama3.2:3b
LLM_PORT=11434

# ===========================================
# Orchestrator
# ===========================================
ORCHESTRATOR_PORT=8002
STT_SERVICE_URL=http://stt:8001
LLM_SERVICE_URL=http://llm:11434
MCP_SERVER_URL=http://mcp-server:8003

# Session management (opcional)
REDIS_URL=redis://redis:6379/0

# ===========================================
# MCP Server
# ===========================================
MCP_PORT=8003
BACKEND_WS_URL=ws://backend:8000/ws/room/voice_control/?role=controller
BACKEND_API_URL=http://backend:8000/api

# WebSocket room config
WS_ROOM_NAME=voice_control
WS_CLIENT_ROLE=controller

# ===========================================
# Backend Connection (existente)
# ===========================================
BACKEND_HOST=backend
BACKEND_PORT=8000

# ===========================================
# Logging
# ===========================================
LOG_LEVEL=INFO
LOG_FORMAT=json
```

---

## 🚀 Flujo de Ejecución Completo

### Ejemplo: "Muestra la capa de congestión"

```
1. [Cliente] → Audio → Orchestrator
   POST http://orchestrator:8002/command/voice
   Body: {audio_file}

2. [Orchestrator] → Audio → STT
   Internal call to http://stt:8001/transcribe
   
3. [STT] → Texto → Orchestrator
   Response: {"text": "muestra la capa de congestión", "confidence": 0.95}

4. [Orchestrator] → Get Context from session
   session_state = {
     "available_layers": [
       {"id": 1, "name": "Congestión", "type": "congestion"},
       {"id": 2, "name": "Velocidad", "type": "speed"}
     ],
     "active_layers": [],
     "bbox": null
   }

5. [Orchestrator] → Build Prompt → LLM
   POST http://llm:11434/api/generate
   Body: {
     "model": "llama3.2:3b",
     "prompt": "...",  # Ver sección de prompts
     "format": "json"
   }

6. [LLM] → Tool Call → Orchestrator
   Response: {
     "response": "{\"tool\": \"set_layer_state\", \"args\": {\"layer_id\": 1, \"is_on\": true}}"
   }

7. [Orchestrator] → Validate JSON → Pydantic
   Valida que el JSON sea correcto y tenga los campos necesarios

8. [Orchestrator] → Execute Tool → MCP Server
   MCP call: tools.call("set_layer_state", {"layer_id": 1, "is_on": true})

9. [MCP Server] → WebSocket Message → Django Backend
   ws.send({
     "type": "set_layer_state",
     "data": {
       "layer_id": 1,
       "state": {"is_on": true}
     }
   })

10. [Django Backend] → Broadcast → All Clients (including Frontend)
    Todos los clientes conectados reciben el update

11. [Frontend] → Update Map
    Muestra la capa de congestión

12. [Orchestrator] → Response Text → Cliente
    Response: {
      "action": "set_layer_state",
      "result": {"success": true},
      "response_text": "He activado la capa de congestión"
    }
```

---

## 📋 Health Checks

Cada servicio debe exponer:

```
GET /health
Response: {
  "status": "healthy",
  "service": "orchestrator",
  "version": "1.0.0",
  "dependencies": {
    "stt": "connected",
    "llm": "connected",
    "mcp": "connected",
    "backend": "connected"
  }
}
```

---

## 🔍 Monitoring y Logs

### Structured Logging

Todos los servicios usan formato JSON:

```json
{
  "timestamp": "2024-01-15T10:30:00Z",
  "level": "INFO",
  "service": "orchestrator",
  "event": "command_executed",
  "data": {
    "command": "muestra congestión",
    "tool": "set_layer_state",
    "duration_ms": 245,
    "success": true
  }
}
```

### Métricas Recomendadas

```python
# Prometheus metrics
- voice_commands_total
- voice_command_duration_seconds
- llm_routing_accuracy
- tool_execution_success_rate
- websocket_messages_sent
```

---

## 🧪 Testing

### 1. Test Individual de Servicios

```bash
# STT
curl -X POST http://localhost:8001/transcribe \
  -F "audio=@test.wav"

# LLM
curl -X POST http://localhost:11434/api/generate \
  -d '{"model": "llama3.2:3b", "prompt": "..."}'

# Orchestrator
curl -X POST http://localhost:8002/command/text \
  -d '{"text": "muestra congestión"}'

# MCP Server (health check)
curl http://localhost:8003/health
```

### 2. Test de Integración

```bash
# End-to-end
curl -X POST http://localhost:8002/command/voice \
  -F "audio=@command.wav"
```

### 3. Test de WebSocket

```python
# Verificar que MCP Server se conecta al backend
# Ver logs del backend para confirmar nueva conexión
```

---

## 🔒 Seguridad

### 1. Network Isolation
- `voice-network`: Solo servicios nuevos
- `backend-network`: Backend + servicios que necesitan acceso

### 2. Authentication (Opcional)
```python
# API Key para llamadas externas
ORCHESTRATOR_API_KEY=secret_key_here
```

### 3. Rate Limiting
```python
# En el gateway o en cada servicio
MAX_REQUESTS_PER_MINUTE=60
```

---

## 📊 Escalabilidad

### Horizontal Scaling

```yaml
orchestrator:
  deploy:
    replicas: 3
  environment:
    - REDIS_URL=redis://redis:6379  # Para compartir sesiones
```

### Resource Limits

```yaml
mcp-server:
  deploy:
    resources:
      limits:
        cpus: '1'
        memory: 1G
      reservations:
        cpus: '0.5'
        memory: 512M
```

---

## 🎯 Próximos Pasos

1. **Setup Base:**
   - [ ] Crear estructura de carpetas
   - [ ] Configurar Docker Compose
   - [ ] Setup de variables de entorno

2. **STT Service:**
   - [ ] Implementar API básica
   - [ ] Integrar Whisper
   - [ ] Testing con audio de prueba

3. **LLM Service:**
   - [ ] Pull Llama 3.2 3B en Ollama
   - [ ] Configurar Modelfile
   - [ ] Test de inferencia básica

4. **Orchestrator:**
   - [ ] Router básico con LLM
   - [ ] Validación con Pydantic
   - [ ] Manejo de sesiones

5. **MCP Server:**
   - [ ] Definir tools básicas
   - [ ] WebSocket client al backend
   - [ ] Testing de tools

6. **Integration Testing:**
   - [ ] Test end-to-end
   - [ ] Verificar broadcast en frontend
   - [ ] Ajustar prompts del LLM

---

## 💡 Decisiones de Diseño

### ¿Por qué servicios separados?

1. **Escalabilidad:** Cada servicio escala independiente
2. **Mantenibilidad:** Cambios aislados
3. **Tecnología específica:** Whisper necesita CUDA, LLM puede estar en otro host
4. **Reutilización:** STT puede usarse para otros proyectos

### ¿Por qué MCP?

1. **Estandarización:** Protocol conocido
2. **Tooling:** SDK, debugging, monitoring
3. **Reutilización:** Tools pueden usarse desde Claude Desktop u otros clientes
4. **Validación automática:** Schemas built-in

### ¿Por qué Orchestrator separado del MCP Server?

1. **Responsabilidad única:** MCP Server solo expone tools
2. **Orchestrator maneja:** routing, sesiones, retries, fallbacks
3. **MCP Server puede usarse sin Orchestrator** (ej: desde Claude Desktop)

---

Esta arquitectura está lista para implementarse paso a paso y conectarse limpiamente con tu backend existente sin modificarlo. ¿Quieres que empecemos con algún servicio específico?
