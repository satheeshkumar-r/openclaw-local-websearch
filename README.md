# OpenClaw Local AI Assistant with Web Search (Ollama + SearXNG)

Run a **private AI assistant on your own computer** — one that can also **search the web** — with no paid cloud service and no data leaving your machine. Everything runs locally in Docker:

- The AI model (**`gemma4:e4b`**, open source) runs through **Ollama**
- Web search is handled privately by **SearXNG**
- You chat with it in your browser

| Piece | What it does |
|-------|--------------|
| **OpenClaw** | The AI assistant you chat with (opens in your browser) |
| **Ollama** | Runs the open-source AI model on your machine (uses your GPU) |
| **SearXNG** | Gives the assistant private web-search ability |

> This guide is written for a **non-technical person**. Follow the steps in order. Where you need to type a command, a **PowerShell** or **Terminal** window is meant (explained in Step 5).

---

## Table of contents
1. [What you need](#1-what-you-need)
2. [Install Docker Desktop](#2-install-docker-desktop)
3. [GPU setup (important for speed)](#3-gpu-setup-important-for-speed)
4. [Get the project files](#4-get-the-project-files)
5. [Create your password file (`.env`)](#5-create-your-password-file-env)
6. [Start everything](#6-start-everything)
7. [Watch the AI model download](#7-watch-the-ai-model-download)
8. [Open the assistant and try web search](#8-open-the-assistant-and-try-web-search)
9. [Stopping and starting again](#9-stopping-and-starting-again)
10. [Troubleshooting](#10-troubleshooting)
11. [How it's configured (reference)](#11-how-its-configured-reference)

---

## 1. What you need

- A computer running **Windows 10/11** (macOS works too, but the GPU steps below are Windows/NVIDIA).
- **At least 16 GB RAM** and **~15 GB free disk space** (the AI model alone is ~9 GB).
- **Strongly recommended: an NVIDIA GPU** (e.g. RTX series, 8 GB+). The assistant is **10–30× faster on a GPU**. It still works on a CPU-only machine, but each reply can take minutes. See [Step 3](#3-gpu-setup-important-for-speed).
- A **stable internet connection** for the first setup only (to download Docker images + the AI model). After that, only web search needs internet.

> ⚠️ **The first-time download is large (~9 GB for the model).** Use a **reliable network**. On an unstable Wi-Fi the download can fail partway — if that happens, switch to a **different network or a phone hotspot** for the download (it resumes where it left off). This is a network issue, not a problem with the setup.

---

## 2. Install Docker Desktop

Docker is the program that runs all three pieces for you.

1. Go to **https://www.docker.com/products/docker-desktop/**
2. Download **Docker Desktop** for your operating system and run the installer with default options.
3. **Restart your computer** if it asks.
4. Open **Docker Desktop** and wait until it says **"Docker Desktop is running"** (whale icon in the taskbar).

> On Windows, Docker Desktop may ask to enable **WSL 2** — click **Yes / OK** to any such prompt. This is normal and required.

Leave Docker Desktop running whenever you want to use the assistant.

---

## 3. GPU setup (important for speed)

The assistant is configured to use an **NVIDIA GPU** so replies are fast. This is already set in `docker-compose.yml` — you just need the driver.

### If your computer HAS an NVIDIA GPU
1. Install the latest **NVIDIA driver** from https://www.nvidia.com/Download/index.aspx (or via GeForce Experience).
2. That's it — Docker Desktop on Windows 11 automatically shares the GPU with containers through WSL 2. No extra "container toolkit" is needed.
3. After you start everything (Step 6), you can confirm the GPU is being used:
   ```powershell
   docker exec ollama_service nvidia-smi
   ```
   If your GPU is listed, you're set. ⚡

### If your computer does NOT have an NVIDIA GPU (only Intel/AMD graphics)
You must **remove the GPU section** from `docker-compose.yml`, or the Ollama container will refuse to start. Open `docker-compose.yml` in Notepad, find this block under `ollama_llm:` and delete it:
```yaml
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: all
              capabilities: [gpu]
```
The assistant will then run on the CPU — it works, but replies are slow (minutes each). On CPU it also helps to lower the context: change `OLLAMA_CONTEXT_LENGTH: "65536"` to `"8192"` in `docker-compose.yml` (web search may then be less reliable, but normal chat is faster).

---

## 4. Get the project files

Copy the whole project folder (the one containing `docker-compose.yml`, `Dockerfile`, `entrypoint.sh`, `README.md`, and the `searxng` folder) onto the computer:

- Copy it via a USB drive, **or**
- If you know Git: `git clone <repository-address> openclaw-local-websearch`

Remember where you put the folder — you'll open it next.

> The Docker project name is set to **`openclaw-local-websearch`** in `docker-compose.yml`, so your containers, network, and volumes use that name (e.g. the model volume is `openclaw-local-websearch_ollama_data`) no matter what you call the folder.

---

## 5. Create your password file (`.env`)

The assistant needs a **secret token** (a password) so only you can open it. There's a template called **`.env.example`**; you'll make a real `.env` from it.

1. Open the project folder.
2. Find **`.env.example`**, make a **copy**, and rename the copy to exactly **`.env`** (no `.example`).
3. Open **`.env`** in Notepad. It looks like:
   ```
   OPENCLAW_GATEWAY_TOKEN=your-gateway-token-here
   ```
4. Replace `your-gateway-token-here` with any long random text (letters + numbers, no spaces), for example:
   ```
   OPENCLAW_GATEWAY_TOKEN=my5ecretT0ken9f83kd82hf83xk29s
   ```
   💡 To generate a strong one automatically, open **PowerShell** and run:
   ```powershell
   -join ((48..57)+(97..122) | Get-Random -Count 40 | ForEach-Object {[char]$_})
   ```
   Copy the result and paste it after the `=`.
5. **Save** the file and **write the token down** — you'll paste it into the browser to log in.

> 🔒 Never share `.env` or upload it anywhere. It is your private password. (It's already excluded from Git by `.gitignore`.)

---

## 6. Start everything

1. Open the project folder in File Explorer.
2. Click the **address bar**, type **`powershell`**, and press **Enter**. A PowerShell window opens *inside* the folder. (On macOS, open **Terminal** in the folder.)
3. Type this and press **Enter**:
   ```powershell
   docker compose up --build
   ```
4. **Wait.** The first run downloads everything:
   - The Ollama and SearXNG images (progress bars appear)
   - It builds the OpenClaw assistant
   - It downloads the AI model **`gemma4:e4b` (~9 GB)** in the background

   Keep this window **open** — closing it stops the assistant. When you see `[gateway] ready`, it's up.

---

## 7. Watch the AI model download

The model downloads quietly in the background. To watch it with a percentage, open a **second** PowerShell/Terminal window (same way as Step 6) and run:

```powershell
docker exec -it ollama_service ollama pull gemma4:e4b
```

You'll see:
```
pulling gemma4:e4b   37% ▕██████        ▏ 3.4 GB/9.1 GB
```

Wait until it says **`success`**, then confirm it's installed:
```powershell
docker exec ollama_service ollama list
```
You should see **`gemma4:e4b`**. ✅ The model is now saved permanently — you never download it again on this machine.

> If the download keeps failing/timing out, it's your network — see [Troubleshooting](#10-troubleshooting).

---

## 8. Open the assistant and try web search

1. Open a browser (Chrome, Edge, etc.).
2. Go to **http://localhost:18789**
3. When asked for a **token**, paste the token from your `.env` file (Step 5).
4. Type **"Hi"** and press Enter.

> ⏳ The **very first reply** is slower because the model loads into the GPU. After that, replies are quick (with a GPU).

**To test web search**, ask something that needs live info, e.g.:
> *What's the weather in Coimbatore today?*

The assistant will search the web via SearXNG and answer with current information. 🎉

---

## 9. Stopping and starting again

**Stop:** in the PowerShell window running it, press **Ctrl + C**, or run:
```powershell
docker compose down
```

**Start again later** (model and settings are remembered — no re-download):
```powershell
docker compose up
```

Open **http://localhost:18789** again whenever you want it.

---

## 10. Troubleshooting

**The AI model download keeps failing / timing out.**
Your network is dropping the large download. Switch to a **different Wi-Fi or a phone hotspot**, then run `docker exec -it ollama_service ollama pull gemma4:e4b`. It resumes from where it stopped. Once finished, it never needs downloading again.

**Replies are extremely slow (minutes each) or you get "no reply" timeouts.**
The model is running on the **CPU** instead of the GPU. Check with:
```powershell
docker exec ollama_service nvidia-smi
```
- Error / "not found" → the GPU isn't reaching the container. Update your NVIDIA driver, fully restart Docker Desktop, and confirm the machine has an NVIDIA GPU. If it has none, follow the CPU instructions in [Step 3](#3-gpu-setup-important-for-speed).
- GPU *is* listed but still slow → the model is a bit larger than your GPU memory and partly runs on CPU. Still works, just not as fast.

**The Ollama container won't start / "could not select device driver nvidia".**
Your machine has no NVIDIA GPU but the GPU section is still in `docker-compose.yml`. Remove that section — see [Step 3](#3-gpu-setup-important-for-speed).

**The assistant replies but never searches the web (answers from memory only).**
The model needs a large enough context to "see" the web-search tool. This is already set (`OLLAMA_CONTEXT_LENGTH: "65536"`). If you lowered it too far, raise it back up. You can also phrase the request clearly, e.g. *"Search the web for …"*.

**The assistant replies "model not found".**
The model download hasn't finished. Complete [Step 7](#7-watch-the-ai-model-download) until it says `success`, then refresh the browser.

**Web search returns nothing / says it can't reach the internet.**
SearXNG needs internet. If your network blocks it, search won't return results, but normal chat with the local model still works. Try a different network.

**The browser page won't open at http://localhost:18789.**
Wait a minute after starting — the gateway needs a moment. Make sure the `docker compose up` window is still open and shows `[gateway] ready`.

**"Docker daemon is not running" or commands do nothing.**
Open **Docker Desktop** and wait until it says *"Docker Desktop is running"*, then try again.

---

## 11. How it's configured (reference)

You don't need to change anything — this explains the choices that were made, and the hard-won reasons behind them.

### Files in this repo
| File | Purpose |
|------|---------|
| `docker-compose.yml` | Defines the 3 services (OpenClaw, Ollama, SearXNG), the GPU, context size, and volumes |
| `Dockerfile` | Builds the OpenClaw assistant image (Node.js + OpenClaw + SearXNG plugin) |
| `entrypoint.sh` | Auto-configures OpenClaw and starts the model download + gateway on every start |
| `searxng/settings.yml` | SearXNG settings — **`json` output format is enabled**, which OpenClaw requires |
| `.env` | Your secret login token (never share) |
| `.env.example` | Template for creating `.env` |

### Key settings and why they matter
- **GPU passthrough** (`deploy.resources… nvidia`) — runs the model on your NVIDIA GPU instead of CPU. This was the single biggest speed fix; on CPU, replies took minutes and timed out.
- **`OLLAMA_CONTEXT_LENGTH: "65536"`** — OpenClaw's built-in system prompt is large (~17k tokens, because it's a full agent with many tool definitions). The context must be big enough to hold the **whole** prompt, otherwise it gets truncated and the **web-search tool definition is cut off** — which is why search silently never ran. `65536` (64K) leaves room for the prompt, search results, and a long conversation. **Pick the value for your GPU's memory:** on an **8 GB GPU** (like an RTX 3070 Ti) `65536` is the practical maximum — the KV cache is ~1 GB and still fits. Do **not** use the model's full `131072` on 8 GB: the ~2 GB KV cache crowds the model out of VRAM and makes replies *slower*. With more VRAM you can raise it; with less (or CPU-only), lower it to `32768` or `16384`.
- **`supportsTools: true`** on the model (in `entrypoint.sh`) — tells OpenClaw the model can use tools, so it actually offers the `web_search` tool. Without this, the model just answers from memory and never searches.
- **`tools.web.search.provider = searxng`** + **`plugins.entries.searxng.config.webSearch.baseUrl`** — points OpenClaw's web search at the local SearXNG container.
- **Trimmed plugins** — unused plugins (browser, canvas, file-transfer, phone-control, talk-voice) are disabled to keep the prompt smaller and replies faster. Only what's needed for **chat + web search** stays on.
- **Named volumes** — `ollama_data` keeps the downloaded model, and `openclaw_config` keeps OpenClaw's settings, so restarts are fast and don't re-download. With the project name set (`name: openclaw-local-websearch`), the full volume names are `openclaw-local-websearch_ollama_data` and `openclaw-local-websearch_openclaw_config`.

### Requirements recap
- NVIDIA GPU + driver for good speed (or edit the compose file for CPU — Step 3)
- ~15 GB disk, 16 GB+ RAM
- Internet for first-time download and for web search

---

That's it. Once the model is downloaded, just run `docker compose up`, open **http://localhost:18789**, and you have your own private, web-searching AI assistant. 🦞
