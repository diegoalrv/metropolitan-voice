# Voice/MCP System for Geospatial Platform

Sistema de control por voz para plataforma de mapas geoespaciales usando LLM routing, MCP tools y WebSocket communication.

## 🎯 Arquitectura

```
Audio → STT (Whisper) → Orchestrator (Llama 3.2 3B) → MCP Server → Backend (Django)
```

El sistema se integra con tu backend existente **sin modificarlo**, actuando como un cliente WebSocket más.

## 📋 Requisitos Previos

- Docker & Docker Compose v2.0+
- Python 3.11+ (para desarrollo local)
- Tu backend Django corriendo y accesible
- (Opcional) GPU con CUDA para mejor performance

## 🚀 Quick Start

### 1. Clonar y Configurar

```bash
# Clonar el repositorio
git clone <repo-url>
cd voice-mcp-system

# Copiar variables de entorno
cp .env.example .env

# Editar .env con tu configuración
nano .env  # o vim, code, etc.
```

**Variables críticas a configurar:**
```bash
# En .env, ajustar:
BACKEND_HOST=host.docker.internal  # o la IP/hostname de tu backend
BACKEND_PORT=8000
WS_ROOM_NAME=voice_control
```

### 2. Crear Estructura de Directorios

```bash
# Crear estructura base
mkdir -p services/{stt,llm,orchestrator,mcp-server,gateway}
mkdir -p shared tests models/{whisper,ollama}

# Ver estructura completa más abajo
```

### 3. Levantar Servicios

```bash
# Pull de imágenes base
docker-compose pull

# Build de servicios
docker-compose build

# Levantar todo
docker-compose up -d

# Ver logs
docker-compose logs -f
```

### 4. Inicializar LLM

```bash
# Descargar modelo Llama 3.2 3B en Ollama
docker exec -it voice-llm ollama pull llama3.2:3b

# Verificar que está disponible
docker exec -it voice-llm ollama list
```

### 5. Verificar Health

```bash
# STT Service
curl http://localhost:8001/health

# Orchestrator
curl http://localhost:8002/health

# MCP Server
curl http://localhost:8003/health

# LLM Service
curl http://localhost:11434/api/tags
```

## 🧪 Testing

### Test Individual de Servicios

```bash
# 1. STT Service - Transcribir audio
curl -X POST http://localhost:8001/transcribe \
  -F "audio=@test_audio.wav"

# Respuesta esperada:
# {"text": "muestra la capa de congestión", "confidence": 0.95, "language": "es"}

# 2. LLM Service - Inferencia directa
curl -X POST http://localhost:11434/api/generate \
  -H "Content-Type: application/json" \
  -d '{
    "model": "llama3.2:3b",
    "prompt": "Responde solo con JSON: {\"tool\": \"set_layer_state\", \"args\": {\"layer_id\": 1, \"is_on\": true}}",
    "format": "json",
    "stream": false
  }'

# 3. Orchestrator - Comando de texto
curl -X POST http://localhost:8002/command/text \
  -H "Content-Type: application/json" \
  -d '{
    "text": "muestra la capa 1",
    "session_id": "test-session"
  }'

# Respuesta esperada:
# {
#   "action": "set_layer_state",
#   "result": {"success": true},
#   "response_text": "He activado la capa 1"
# }
```

### Test End-to-End

```bash
# Comando de voz completo
curl -X POST http://localhost:8002/command/voice \
  -F "audio=@command.wav"
```

## 📁 Estructura del Proyecto

```
voice-mcp-system/
├── docker-compose.yml           # Definición de servicios
├── .env                         # Variables de entorno
├── .env.example                 # Template de variables
├── README.md                    # Este archivo
├── voice_mcp_architecture.md    # Documentación detallada
│
├── services/                    # Microservicios
│   ├── stt/                     # Speech-to-Text
│   │   ├── Dockerfile
│   │   ├── requirements.txt
│   │   ├── main.py              # FastAPI app
│   │   ├── whisper_service.py   # Whisper wrapper
│   │   ├── audio_utils.py       # Procesamiento de audio
│   │   └── config.py
│   │
│   ├── orchestrator/            # Router principal
│   │   ├── Dockerfile
│   │   ├── requirements.txt
│   │   ├── main.py              # FastAPI app
│   │   ├── router.py            # LLM routing logic
│   │   ├── session_manager.py   # Gestión de sesiones
│   │   ├── mcp_client.py        # Cliente MCP
│   │   ├── validators.py        # Schemas Pydantic
│   │   ├── config.py
│   │   └── prompts/
│   │       ├── router_prompt.txt      # Prompt para LLM
│   │       └── examples.json          # Ejemplos few-shot
│   │
│   ├── mcp-server/              # MCP Tools
│   │   ├── Dockerfile
│   │   ├── requirements.txt
│   │   ├── server.py            # MCP server
│   │   ├── ws_client.py         # WebSocket client
│   │   ├── config.py
│   │   ├── tools/
│   │   │   ├── __init__.py
│   │   │   ├── layers.py        # Tools de capas
│   │   │   ├── time.py          # Tools de tiempo
│   │   │   ├── selection.py     # Tools de selección
│   │   │   └── context.py       # Tools de contexto
│   │   └── schemas.py           # Schemas de tools
│   │
│   └── gateway/                 # API Gateway (opcional)
│       ├── nginx.conf
│       └── logs/
│
├── shared/                      # Código compartido
│   ├── __init__.py
│   ├── schemas.py               # Schemas comunes
│   ├── config.py                # Config compartida
│   ├── utils.py
│   └── ws_client.py             # Cliente WebSocket reutilizable
│
├── tests/                       # Tests
│   ├── __init__.py
│   ├── test_stt.py
│   ├── test_orchestrator.py
│   ├── test_mcp_tools.py
│   ├── test_integration.py
│   └── fixtures/
│       ├── audio_samples/
│       └── mock_responses/
│
├── models/                      # Modelos descargados
│   ├── whisper/                 # Cache de Whisper
│   └── ollama/                  # Cache de Ollama
│
├── docs/                        # Documentación
│   ├── api.md                   # API Reference
│   ├── tools.md                 # MCP Tools Reference
│   ├── deployment.md            # Guía de deployment
│   └── prompts.md               # Prompt engineering
│
└── scripts/                     # Scripts de utilidad
    ├── setup.sh                 # Setup inicial
    ├── pull_models.sh           # Descargar modelos
    ├── test_all.sh              # Run all tests
    └── deploy.sh                # Deploy a producción
```

## 🔧 Desarrollo Local

### Setup de Entorno Virtual

```bash
# Crear venv para cada servicio
cd services/orchestrator
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### Correr Servicios Individualmente

```bash
# STT
cd services/stt
uvicorn main:app --reload --port 8001

# Orchestrator
cd services/orchestrator
uvicorn main:app --reload --port 8002

# MCP Server
cd services/mcp-server
python server.py
```

### Hot Reload

Los volúmenes están montados para desarrollo. Cambios en el código se reflejan automáticamente.

## 📊 Monitoring

### Logs

```bash
# Todos los servicios
docker-compose logs -f

# Servicio específico
docker-compose logs -f orchestrator

# Últimas 100 líneas
docker-compose logs --tail=100 mcp-server
```

### Métricas (Opcional)

Si habilitas `ENABLE_METRICS=true`:

```bash
# Prometheus metrics
curl http://localhost:8002/metrics

# Ejemplos de métricas:
# - voice_commands_total
# - voice_command_duration_seconds
# - llm_routing_accuracy
# - tool_execution_success_rate
```

## 🐛 Troubleshooting

### Backend no se conecta

```bash
# Verificar que el backend está corriendo
curl http://localhost:8000/api/layer/

# Verificar red Docker
docker network inspect voice-network

# Test WebSocket desde container
docker exec -it voice-mcp-server curl -v ws://host.docker.internal:8000/ws/room/voice_control/?role=controller
```

### Whisper muy lento

```bash
# Cambiar a modelo más pequeño en .env
WHISPER_MODEL=small  # o base, o tiny

# O habilitar GPU (si tienes)
DEVICE=cuda
```

### LLM no responde JSON válido

```bash
# Ver logs del orchestrator
docker-compose logs orchestrator

# El orchestrator tiene retry automático
# Verificar temperatura (más bajo = más determinístico)
LLM_TEMPERATURE=0.05
```

### WebSocket se desconecta

```bash
# Ver logs del MCP Server
docker-compose logs mcp-server

# Aumentar intentos de reconexión
WS_RECONNECT_ATTEMPTS=10
WS_RECONNECT_DELAY=5
```

## 🚢 Deployment a Producción

### 1. Build para Producción

```bash
# Usar .env.production
cp .env.example .env.production
nano .env.production

# Build con optimizaciones
docker-compose -f docker-compose.yml -f docker-compose.prod.yml build
```

### 2. Recomendaciones

- Usar GPU para Whisper (mucho más rápido)
- Modelo `large-v3` para mejor accuracy
- Habilitar autenticación con API Key
- Setup de HTTPS/WSS en el gateway
- Monitoring con Prometheus + Grafana
- Rate limiting en el gateway

### 3. Escalabilidad

```bash
# Múltiples instancias de orchestrator
docker-compose up -d --scale orchestrator=3

# Usar Redis para sesiones compartidas
REDIS_URL=redis://redis:6379/0
```

## 🤝 Contribuir

Ver `CONTRIBUTING.md` para guidelines.

## 📝 Licencia

Ver `LICENSE` file.

## 🔗 Links Útiles

- [MCP Documentation](https://modelcontextprotocol.io/)
- [Ollama](https://ollama.ai/)
- [OpenAI Whisper](https://github.com/openai/whisper)
- [FastAPI](https://fastapi.tiangolo.com/)

## 📞 Soporte

Para problemas o preguntas:
- Abrir un issue en GitHub
- Consultar `docs/` para más documentación
- Ver `voice_mcp_architecture.md` para detalles técnicos

## 🎓 Próximos Pasos

1. Implementar cada servicio siguiendo la estructura
2. Configurar prompts del LLM
3. Definir schemas de las tools
4. Testing end-to-end
5. Ajustar configuración según tu backend

**Nota:** Esta es la estructura base. Los archivos de implementación se generarán en el siguiente paso según tus necesidades específicas.
