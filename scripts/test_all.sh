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
