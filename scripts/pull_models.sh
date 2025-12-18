#!/bin/bash
echo "🔽 Descargando modelos..."
docker exec -it voice-llm ollama pull llama3.2:3b
echo "✓ Modelo Llama 3.2 3B descargado"
