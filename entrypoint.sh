#!/bin/bash
# Configures OpenClaw on every start, then launches the gateway.
# Config is idempotent (safe to re-run) and persists in the openclaw_config volume.
set -e

echo "[openclaw] Applying config..."

# --- Gateway ---
openclaw config set gateway.mode local
openclaw config set agents.defaults.memorySearch.enabled false
mkdir -p ~/.openclaw/agents/main/sessions
if [ -n "$OPENCLAW_GATEWAY_TOKEN" ]; then
    openclaw config set gateway.auth.token "$OPENCLAW_GATEWAY_TOKEN"
fi

# --- Model provider (local Ollama) ---
openclaw config set models.providers.ollama.baseUrl "http://ollama_service:11434"
openclaw config set models.providers.ollama.apiKey "ollama-local"
openclaw config set models.providers.ollama.api "ollama"
# Declare the model with supportsTools=true, or OpenClaw never offers the
# web_search tool and the model can't search.
openclaw config set models.providers.ollama.models '[{"id":"gemma4:e4b","name":"gemma4:e4b","reasoning":false,"input":["text","image","audio"],"contextWindow":131072,"maxTokens":8192,"compat":{"supportsUsageInStreaming":true,"supportsTools":true},"api":"ollama"}]' --strict-json
openclaw config set agents.defaults.model "ollama/gemma4:e4b"

# --- Web search (SearXNG, plugin pre-installed in the image) ---
openclaw config set tools.web.search.provider "searxng"
openclaw config set plugins.entries.searxng.config.webSearch.baseUrl "http://searxng_service:8080"
openclaw config set plugins.entries.searxng.config.webSearch.categories "general,news"
openclaw config set plugins.entries.searxng.config.webSearch.language "en"

# Disable plugins unused for chat + web search — keeps the system prompt smaller
# and replies faster.
for p in browser canvas file-transfer phone-control talk-voice; do
    openclaw config set plugins.entries.$p.enabled false || true
done

# --- Model download (background) ---
echo "[ollama] Waiting for Ollama..."
until curl -sf http://ollama_service:11434/ > /dev/null 2>&1; do
    sleep 2
done
echo "[ollama] Ready. Pulling gemma4:e4b in background (gateway starts now)..."
(
    curl -s http://ollama_service:11434/api/pull \
        -d '{"model":"gemma4:e4b","stream":false}' \
        -H "Content-Type: application/json" > /dev/null 2>&1 \
    && echo "[ollama] gemma4:e4b pull complete."
) &

# --- Start the gateway (foreground) ---
echo "[openclaw] Starting gateway..."
exec openclaw gateway --port 18789 --bind lan
