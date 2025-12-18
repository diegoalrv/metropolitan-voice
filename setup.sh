#!/bin/bash

# ==============================================================================
# Voice/MCP System - Setup Script
# ==============================================================================
# Este script crea la estructura completa de carpetas y archivos base
# ==============================================================================

set -e  # Exit on error

echo "🚀 Voice/MCP System - Setup Script"
echo "=================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ==============================================================================
# Funciones de Utilidad
# ==============================================================================

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo "ℹ $1"
}

# ==============================================================================
# Crear Estructura de Directorios
# ==============================================================================

echo "📁 Creando estructura de directorios..."
echo ""

# Root directories
mkdir -p services/{stt,orchestrator,mcp-server,gateway}
mkdir -p shared tests models/{whisper,ollama}
mkdir -p docs scripts

# STT Service
mkdir -p services/stt/app
print_success "services/stt/"

# Orchestrator Service
mkdir -p services/orchestrator/{app,prompts}
print_success "services/orchestrator/"

# MCP Server
mkdir -p services/mcp-server/{app,tools}
print_success "services/mcp-server/"

# Gateway
mkdir -p services/gateway/logs
print_success "services/gateway/"

# Tests
mkdir -p tests/fixtures/{audio_samples,mock_responses}
print_success "tests/"

# Shared
print_success "shared/"

# Docs
print_success "docs/"

# Scripts
print_success "scripts/"

echo ""

# ==============================================================================
# Crear Archivos Base
# ==============================================================================

echo "📝 Creando archivos base..."
echo ""

# ------------------------------------------------------------------------------
# STT Service
# ------------------------------------------------------------------------------

cat > services/stt/Dockerfile << 'EOF'
FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    ffmpeg \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application
COPY . .

EXPOSE 8001

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8001"]
EOF
print_success "services/stt/Dockerfile"

cat > services/stt/requirements.txt << 'EOF'
fastapi==0.104.1
uvicorn[standard]==0.24.0
python-multipart==0.0.6
openai-whisper==20231117
torch==2.1.0
numpy==1.24.3
pydantic==2.4.2
python-dotenv==1.0.0
EOF
print_success "services/stt/requirements.txt"

cat > services/stt/main.py << 'EOF'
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
EOF
print_success "services/stt/main.py"

# ------------------------------------------------------------------------------
# Orchestrator Service
# ------------------------------------------------------------------------------

cat > services/orchestrator/Dockerfile << 'EOF'
FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application
COPY . .

EXPOSE 8002

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8002"]
EOF
print_success "services/orchestrator/Dockerfile"

cat > services/orchestrator/requirements.txt << 'EOF'
fastapi==0.104.1
uvicorn[standard]==0.24.0
pydantic==2.4.2
httpx==0.25.1
python-dotenv==1.0.0
redis==5.0.1
mcp==0.1.0
python-multipart==0.0.6
EOF
print_success "services/orchestrator/requirements.txt"

cat > services/orchestrator/main.py << 'EOF'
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
EOF
print_success "services/orchestrator/main.py"

# ------------------------------------------------------------------------------
# MCP Server
# ------------------------------------------------------------------------------

cat > services/mcp-server/Dockerfile << 'EOF'
FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application
COPY . .

EXPOSE 8003

CMD ["python", "server.py"]
EOF
print_success "services/mcp-server/Dockerfile"

cat > services/mcp-server/requirements.txt << 'EOF'
mcp==0.1.0
websocket-client==1.6.4
pydantic==2.4.2
python-dotenv==1.0.0
fastapi==0.104.1
uvicorn[standard]==0.24.0
EOF
print_success "services/mcp-server/requirements.txt"

cat > services/mcp-server/server.py << 'EOF'
from fastapi import FastAPI
import logging

app = FastAPI(title="MCP Server", version="1.0.0")

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "service": "mcp-server",
        "version": "1.0.0",
        "websocket": "disconnected"
    }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8003)
EOF
print_success "services/mcp-server/server.py"

# ------------------------------------------------------------------------------
# Gateway
# ------------------------------------------------------------------------------

cat > services/gateway/nginx.conf << 'EOF'
events {
    worker_connections 1024;
}

http {
    upstream orchestrator {
        server orchestrator:8002;
    }

    upstream stt {
        server stt:8001;
    }

    server {
        listen 80;
        server_name _;

        # Health check
        location /health {
            return 200 "OK";
            add_header Content-Type text/plain;
        }

        # Orchestrator
        location /api/ {
            proxy_pass http://orchestrator/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # STT
        location /stt/ {
            proxy_pass http://stt/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }
    }
}
EOF
print_success "services/gateway/nginx.conf"

# ------------------------------------------------------------------------------
# Shared
# ------------------------------------------------------------------------------

cat > shared/__init__.py << 'EOF'
"""Shared utilities and schemas"""
EOF
print_success "shared/__init__.py"

cat > shared/schemas.py << 'EOF'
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
EOF
print_success "shared/schemas.py"

# ------------------------------------------------------------------------------
# Tests
# ------------------------------------------------------------------------------

cat > tests/__init__.py << 'EOF'
"""Test suite for voice/mcp system"""
EOF
print_success "tests/__init__.py"

# ------------------------------------------------------------------------------
# Scripts
# ------------------------------------------------------------------------------

cat > scripts/pull_models.sh << 'EOF'
#!/bin/bash
echo "🔽 Descargando modelos..."
docker exec -it voice-llm ollama pull llama3.2:3b
echo "✓ Modelo Llama 3.2 3B descargado"
EOF
chmod +x scripts/pull_models.sh
print_success "scripts/pull_models.sh"

cat > scripts/test_all.sh << 'EOF'
#!/bin/bash
set -e

echo "🧪 Running all tests..."

# Test STT
echo "Testing STT..."
curl -f http://localhost:8001/health || exit 1

# Test Orchestrator
echo "Testing Orchestrator..."
curl -f http://localhost:8002/health || exit 1

# Test MCP Server
echo "Testing MCP Server..."
curl -f http://localhost:8003/health || exit 1

echo "✓ All tests passed!"
EOF
chmod +x scripts/test_all.sh
print_success "scripts/test_all.sh"

# ------------------------------------------------------------------------------
# Docs
# ------------------------------------------------------------------------------

cat > docs/api.md << 'EOF'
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
EOF
print_success "docs/api.md"

echo ""

# ==============================================================================
# Crear .gitignore
# ==============================================================================

cat > .gitignore << 'EOF'
# Environment
.env
.env.local
.env.*.local

# Python
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
venv/
env/
ENV/

# Models
models/whisper/*
models/ollama/*
!models/.gitkeep

# Logs
*.log
services/gateway/logs/*
!services/gateway/logs/.gitkeep

# Docker
docker-compose.override.yml

# IDE
.vscode/
.idea/
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db

# Testing
.pytest_cache/
.coverage
htmlcov/

# Sessions
services/orchestrator/sessions/*
!services/orchestrator/sessions/.gitkeep
EOF
print_success ".gitignore"

# ==============================================================================
# Crear .gitkeep en carpetas vacías
# ==============================================================================

touch models/whisper/.gitkeep
touch models/ollama/.gitkeep
touch services/gateway/logs/.gitkeep
mkdir -p services/orchestrator/sessions
touch services/orchestrator/sessions/.gitkeep
touch tests/fixtures/audio_samples/.gitkeep
touch tests/fixtures/mock_responses/.gitkeep

# ==============================================================================
# Resumen
# ==============================================================================

echo ""
echo "=================================="
echo "✅ Setup completado!"
echo "=================================="
echo ""
echo "📁 Estructura creada:"
echo "   - 4 servicios (stt, orchestrator, mcp-server, gateway)"
echo "   - Dockerfiles y requirements"
echo "   - Archivos base de aplicación"
echo "   - Scripts de utilidad"
echo "   - Documentación"
echo ""
echo "🚀 Próximos pasos:"
echo ""
echo "1. Configurar variables de entorno:"
echo "   cp .env.example .env"
echo "   nano .env"
echo ""
echo "2. Levantar servicios:"
echo "   docker-compose up -d"
echo ""
echo "3. Descargar modelos:"
echo "   ./scripts/pull_models.sh"
echo ""
echo "4. Verificar health:"
echo "   ./scripts/test_all.sh"
echo ""
echo "5. Implementar la lógica en cada servicio"
echo ""
echo "📖 Ver README.md para más información"
echo ""
