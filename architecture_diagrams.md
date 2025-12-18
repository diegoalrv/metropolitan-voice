# Diagramas de Arquitectura Voice/MCP System

## 1. Arquitectura de Servicios Completa

```mermaid
graph TB
    subgraph "NUEVOS SERVICIOS"
        A[Cliente/Micrófono] -->|audio| B[STT Service<br/>Whisper<br/>:8001]
        B -->|texto| C[Orchestrator<br/>Router<br/>:8002]
        C <-->|inferencia| D[LLM Service<br/>Llama 3.2 3B<br/>:11434]
        C <-->|MCP protocol| E[MCP Server<br/>Tools<br/>:8003]
        C -.->|sesiones| F[Redis<br/>:6379]
    end
    
    subgraph "BACKEND EXISTENTE"
        G[Django Backend<br/>WebSocket<br/>:8000]
        H[PostgreSQL<br/>Database]
        I[Redis<br/>Channels]
        J[Frontend<br/>React/Vue]
    end
    
    E -->|WebSocket<br/>Cliente| G
    G --> H
    G --> I
    G --> J
    
    style A fill:#e1f5ff
    style B fill:#fff3e0
    style C fill:#f3e5f5
    style D fill:#e8f5e9
    style E fill:#fff9c4
    style F fill:#ffebee
    style G fill:#e0f2f1
    style H fill:#f1f8e9
    style I fill:#fce4ec
    style J fill:#e8eaf6
```

## 2. Flujo de Comando de Voz

```mermaid
sequenceDiagram
    participant U as Usuario
    participant S as STT Service
    participant O as Orchestrator
    participant L as LLM Service
    participant M as MCP Server
    participant B as Backend Django
    participant F as Frontend
    
    U->>S: Audio WAV/MP3
    activate S
    S->>S: Whisper transcribe
    S-->>O: "muestra congestión"
    deactivate S
    
    activate O
    O->>O: Get session context
    O->>L: Prompt + context + tools
    activate L
    L->>L: Generate JSON
    L-->>O: {"tool": "set_layer_state", ...}
    deactivate L
    
    O->>O: Validate with Pydantic
    
    alt JSON válido
        O->>M: MCP call
        activate M
        M->>B: WebSocket message
        activate B
        B->>B: Update DB
        B-->>F: Broadcast update
        B-->>M: Success
        deactivate B
        M-->>O: Tool result
        deactivate M
        O-->>U: "Capa activada"
    else JSON inválido
        O->>L: Retry con corrección
        L-->>O: JSON corregido
        O->>M: MCP call (retry)
    end
    
    deactivate O
```

## 3. Arquitectura Detallada por Capas

```mermaid
graph LR
    subgraph "Presentation Layer"
        A1[Audio Input]
        A2[Text Input]
        A3[API Gateway<br/>nginx:80]
    end
    
    subgraph "Application Layer"
        B1[STT Service<br/>FastAPI]
        B2[Orchestrator<br/>FastAPI]
        B3[Session Manager]
        B4[Router Logic]
    end
    
    subgraph "AI/ML Layer"
        C1[Whisper Model]
        C2[Ollama Server]
        C3[Llama 3.2 3B]
    end
    
    subgraph "Integration Layer"
        D1[MCP Server]
        D2[Tool Registry]
        D3[WS Client]
    end
    
    subgraph "Backend Layer"
        E1[Django Channels]
        E2[WebSocket Handler]
        E3[REST API]
    end
    
    subgraph "Data Layer"
        F1[(PostgreSQL)]
        F2[(Redis)]
    end
    
    A1 --> B1
    A2 --> B2
    A3 --> B2
    B1 --> C1
    B2 --> B3
    B2 --> B4
    B4 --> C2
    C2 --> C3
    B2 --> D1
    D1 --> D2
    D1 --> D3
    D3 --> E1
    E1 --> E2
    E1 --> E3
    E2 --> F1
    E2 --> F2
    
    style A1 fill:#e1f5ff
    style A2 fill:#e1f5ff
    style A3 fill:#e1f5ff
    style B1 fill:#fff3e0
    style B2 fill:#f3e5f5
    style B3 fill:#f3e5f5
    style B4 fill:#f3e5f5
    style C1 fill:#fff3e0
    style C2 fill:#e8f5e9
    style C3 fill:#e8f5e9
    style D1 fill:#fff9c4
    style D2 fill:#fff9c4
    style D3 fill:#fff9c4
    style E1 fill:#e0f2f1
    style E2 fill:#e0f2f1
    style E3 fill:#e0f2f1
    style F1 fill:#f1f8e9
    style F2 fill:#fce4ec
```

## 4. Comunicación entre Contenedores Docker

```mermaid
graph TB
    subgraph "Docker Network: voice-network"
        STT[stt:8001]
        ORC[orchestrator:8002]
        LLM[llm:11434]
        MCP[mcp-server:8003]
        GW[gateway:80]
        REDIS[redis:6379]
    end
    
    subgraph "Host / External"
        BACKEND[backend:8000<br/>Django]
        CLIENT[Client]
    end
    
    CLIENT -->|HTTP| GW
    GW -->|proxy| ORC
    GW -->|proxy| STT
    
    ORC <-->|HTTP| STT
    ORC <-->|HTTP| LLM
    ORC <-->|HTTP/SSE| MCP
    ORC -.->|optional| REDIS
    
    MCP -->|WebSocket| BACKEND
    
    style STT fill:#fff3e0
    style ORC fill:#f3e5f5
    style LLM fill:#e8f5e9
    style MCP fill:#fff9c4
    style GW fill:#e1f5ff
    style REDIS fill:#ffebee
    style BACKEND fill:#e0f2f1
    style CLIENT fill:#e8eaf6
```

## 5. Diagrama de Estados del Orchestrator

```mermaid
stateDiagram-v2
    [*] --> Idle
    
    Idle --> ReceiveCommand: Audio/Text input
    ReceiveCommand --> Transcribing: Audio input
    ReceiveCommand --> Routing: Text input
    
    Transcribing --> Routing: STT complete
    
    Routing --> LLMInference: Build prompt
    LLMInference --> Validating: JSON response
    
    Validating --> Executing: Valid JSON
    Validating --> Retry: Invalid JSON
    
    Retry --> LLMInference: Retry count < max
    Retry --> Fallback: Max retries reached
    
    Executing --> MCPCall: Tool validated
    MCPCall --> Success: Tool executed
    MCPCall --> Error: Tool failed
    
    Success --> Response: Build response
    Error --> Response: Build error message
    Fallback --> Response: Build fallback
    
    Response --> Idle: Send to user
    
    note right of LLMInference
        Temperature: 0.1
        Format: JSON only
        Context included
    end note
    
    note right of Validating
        Pydantic schemas
        Tool args validation
        Type checking
    end note
    
    note right of MCPCall
        WebSocket to backend
        Await confirmation
        Handle broadcast
    end note
```

## 6. Arquitectura de Deployment (Producción)

```mermaid
graph TB
    subgraph "Load Balancer"
        LB[Nginx / HAProxy]
    end
    
    subgraph "Voice Services Cluster"
        ORC1[Orchestrator 1]
        ORC2[Orchestrator 2]
        ORC3[Orchestrator 3]
        STT1[STT 1<br/>GPU]
        STT2[STT 2<br/>GPU]
    end
    
    subgraph "AI Services"
        LLM1[LLM 1<br/>GPU]
        LLM2[LLM 2<br/>GPU]
    end
    
    subgraph "Integration"
        MCP1[MCP Server 1]
        MCP2[MCP Server 2]
    end
    
    subgraph "State Management"
        REDIS[(Redis Cluster)]
    end
    
    subgraph "Backend Services"
        BACKEND[Django/Channels<br/>Multiple instances]
        PG[(PostgreSQL<br/>Primary/Replica)]
        REDIS_B[(Redis<br/>Channels)]
    end
    
    subgraph "Monitoring"
        PROM[Prometheus]
        GRAF[Grafana]
        ELK[ELK Stack]
    end
    
    LB --> ORC1
    LB --> ORC2
    LB --> ORC3
    
    ORC1 --> STT1
    ORC2 --> STT1
    ORC3 --> STT2
    
    ORC1 --> LLM1
    ORC2 --> LLM2
    ORC3 --> LLM1
    
    ORC1 --> MCP1
    ORC2 --> MCP2
    ORC3 --> MCP1
    
    ORC1 -.-> REDIS
    ORC2 -.-> REDIS
    ORC3 -.-> REDIS
    
    MCP1 --> BACKEND
    MCP2 --> BACKEND
    
    BACKEND --> PG
    BACKEND --> REDIS_B
    
    ORC1 -.-> PROM
    ORC2 -.-> PROM
    ORC3 -.-> PROM
    STT1 -.-> PROM
    STT2 -.-> PROM
    MCP1 -.-> PROM
    MCP2 -.-> PROM
    
    PROM --> GRAF
    
    ORC1 -.-> ELK
    ORC2 -.-> ELK
    ORC3 -.-> ELK
    
    style LB fill:#e1f5ff
    style REDIS fill:#ffebee
    style REDIS_B fill:#fce4ec
    style PG fill:#f1f8e9
    style PROM fill:#fff3e0
    style GRAF fill:#fff3e0
    style ELK fill:#fff3e0
```

## 7. Data Flow - Ejemplo Completo

```mermaid
flowchart LR
    A[Usuario dice:<br/>'Muestra congestión'] --> B{Audio o Texto?}
    
    B -->|Audio| C[STT Service]
    B -->|Texto| D[Orchestrator]
    
    C --> D
    
    D --> E[Get Session Context]
    E --> F{Context exists?}
    
    F -->|No| G[Create new session]
    F -->|Yes| H[Load context]
    
    G --> I[Build LLM Prompt]
    H --> I
    
    I --> J[LLM Inference<br/>Llama 3.2 3B]
    J --> K{Valid JSON?}
    
    K -->|No| L{Retry < 2?}
    L -->|Yes| M[Prompt correction]
    M --> J
    L -->|No| N[Fallback response]
    
    K -->|Yes| O[Pydantic Validation]
    O --> P{Args valid?}
    
    P -->|No| N
    P -->|Yes| Q[Execute MCP Tool]
    
    Q --> R[WebSocket to Backend]
    R --> S[Backend updates DB]
    S --> T[Broadcast to all clients]
    T --> U[Frontend updates map]
    
    Q --> V[Build response text]
    V --> W[Return to user]
    
    N --> W
    
    style A fill:#e1f5ff
    style C fill:#fff3e0
    style D fill:#f3e5f5
    style J fill:#e8f5e9
    style Q fill:#fff9c4
    style R fill:#e0f2f1
    style S fill:#e0f2f1
    style T fill:#e0f2f1
    style U fill:#e8eaf6
    style W fill:#c8e6c9
```

## Notas

- **Colores**: Cada capa/servicio tiene un color consistente en todos los diagramas
- **Líneas sólidas**: Comunicación síncrona
- **Líneas punteadas**: Comunicación opcional/asíncrona
- **Flechas bidireccionales**: Request/Response
- **Flechas unidireccionales**: Fire and forget / Streaming

## Uso

Para renderizar estos diagramas:
1. GitHub Markdown: Se renderizan automáticamente
2. VS Code: Instalar extensión "Markdown Preview Mermaid Support"
3. Online: https://mermaid.live/
4. Documentación: Incluir en README o docs/

## Exportar

```bash
# Instalar mermaid-cli
npm install -g @mermaid-js/mermaid-cli

# Generar PNG
mmdc -i diagrams.md -o architecture.png

# Generar SVG
mmdc -i diagrams.md -o architecture.svg
```
