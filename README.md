# CyberKit UI

**Welcome to CyberKit UI — Simplifying Cybersecurity for Everyone.**  
Scan, analyze, and secure your systems with ease: a **React + Tailwind** dashboard on a **Flask** API, with risk scoring, PDF reports, and guided checks.

## Project layout

- `backend/` — Flask app (`app.py`), services, `wordlist.txt`, `requirements.txt`
- `frontend/` — Vite + React + Tailwind (`src/`)

## Prerequisites

- **Python 3.10+**
- **Node.js 18+** and npm
- **Nmap** installed and on your `PATH` (for port scanning only)

## Backend setup

```powershell
cd backend
pip install -r requirements.txt
python app.py
```

API base: `http://127.0.0.1:5000`  
Health check: `GET http://127.0.0.1:5000/api/health`

**Environment (optional):** see `backend/.env.example`. Key variables:

| Variable | Purpose |
|----------|---------|
| `CORS_ORIGINS` | `*` or comma-separated list (tighten in production). |
| `CYBERKIT_STATIC` | Absolute path to a Vite `dist` folder to serve the SPA from the same origin as `/api`. |
| `PORT` / `FLASK_HOST` / `FLASK_DEBUG` | Dev server only (`python app.py`). |

If you run the backend from the repo layout after `npm run build`, Flask **auto-detects** `../frontend/dist` next to `backend/` and serves the UI (no `CYBERKIT_STATIC` needed).

### Main endpoints (JSON unless noted)

| Method | Path | Body |
|--------|------|------|
| POST | `/api/scan/port` | `{ "target": "host" }` |
| POST | `/api/scan/hash` | `{ "hash": "..." }` |
| POST | `/api/scan/url` | `{ "url": "..." }` |
| POST | `/api/scan/subdomain` | `{ "domain": "example.com" }` |
| POST | `/api/scan/password` | `{ "password": "..." }` |
| POST | `/api/scan/whois` | `{ "domain": "example.com" }` |
| POST | `/api/score` | `{ "context": { ... } }` |
| POST | `/api/full-scan` | `{ "target": "example.com", "include_port": false }` — URL + subdomains + WHOIS (+ optional Nmap) + score |
| POST | `/api/explain` | `{ "scan_type": "port", "payload": {}, "mode": "beginner" }` |
| POST | `/api/report/pdf` | Full report object → **PDF file** |

## Frontend setup

```powershell
cd frontend
npm install
npm run dev
```

Open **http://127.0.0.1:5173** (Vite is configured to bind to this address). The dev server proxies `/api` to the Flask backend on port **5000**, so run both processes together.

### Troubleshooting: `http://127.0.0.1:5173` not working

1. **`npm install` / `npm run dev` errors mentioning `.msi` or `spawn … ENOENT`**  
   On some Windows setups the **`ComSpec`** environment variable is wrong (it may point at `node-v24…x64.msi` instead of `cmd.exe`). npm then cannot run install scripts.  
   - **Permanent fix:** Windows → *Environment Variables* → **ComSpec** → set to `C:\Windows\System32\cmd.exe` (or run `setx ComSpec "C:\Windows\System32\cmd.exe"` and sign out/in).  
   - **Per-session fix (PowerShell):**  
     `$env:ComSpec = "$env:SystemRoot\System32\cmd.exe"`  
     then `cd frontend` → `npm install` → `npm run dev`.  
   - **Helper script:** from `frontend/`, run `powershell -ExecutionPolicy Bypass -File .\dev.ps1` (it corrects `ComSpec` when needed, installs deps, starts Vite).

2. **Page loads on `http://localhost:5173` but not on `127.0.0.1`**  
   This project sets `server.host: "127.0.0.1"` in `vite.config.js` so both should match. Restart `npm run dev` after pulling changes.

3. **Empty screen / API errors**  
   Start the backend (`python app.py` in `backend/`) so `/api` proxy has something to talk to.

Production build:

```powershell
cd frontend
npm run build
npm run preview
```

`npm run preview` uses `vite.config.js` **preview** proxy: `/api` → `http://127.0.0.1:5000` (start Flask separately).

## Hosting (production)

You can ship **one container / one process** (Flask serves `dist/` + `/api`), **Docker**, or **nginx + WSGI**.

### Docker (recommended)

From the **repository root** (where `Dockerfile` lives):

```bash
docker compose up --build
```

Open **http://127.0.0.1:8080** — UI and API share the same origin (`/api/...`).

Override CORS for split frontends:

```yaml
environment:
  CORS_ORIGINS: "https://your-spa-host.com"
```

### 1. Build the frontend

```powershell
cd frontend
npm run build
```

Output: `frontend/dist/` (HTML/JS/CSS).

### 2. Run with Gunicorn (Linux/macOS) or Waitress (Windows)

Dependencies are in `requirements.txt`. Use the **`wsgi`** entry point:

```bash
cd backend
gunicorn -w 2 -b 0.0.0.0:8080 wsgi:app
```

```powershell
cd backend
waitress-serve --listen=0.0.0.0:8080 wsgi:app
```

With `frontend/dist` built at `../frontend/dist`, Flask serves the SPA automatically. Or set `CYBERKIT_STATIC` to your `dist` path.

**Security / ops:** do not expose Nmap-heavy endpoints to the public internet without auth; add rate limits and use only on trusted networks or with login.

### 3. Example nginx (same host, `/api` → Flask)

```nginx
server {
    listen 443 ssl;
    server_name yoursite.com;

    root /var/www/cyberkit/dist;
    try_files $uri $uri/ /index.html;

    location /api/ {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Copy `frontend/dist/*` to `/var/www/cyberkit/dist` (or your chosen path). No `VITE_` variable is needed if UI and API share the same site and `/api` is proxied.

### 4. Split hosting (UI on Netlify/Vercel, API on Railway/Render)

1. Deploy Flask to a host that gives you a URL like `https://cyberkit-api.onrender.com`.
2. Create `frontend/.env.production` with:
   `VITE_API_BASE_URL=https://cyberkit-api.onrender.com`
3. Run `npm run build` and deploy `dist/` to the static host.
4. Set **`CORS_ORIGINS`** on the API to your static site origin (comma-separated if multiple). Default is `*` for easy demos only.

### 5. Managed “easy” platforms

| Piece | Examples |
|--------|----------|
| Static UI | Netlify, Vercel, Cloudflare Pages, GitHub Pages |
| Flask API | Railway, Render, Fly.io, Google Cloud Run, Azure App Service |
| Both on one VM | DigitalOcean droplet, AWS EC2, Lightsail + nginx |

---

## Responsible use

Only scan systems and domains you own or have **explicit permission** to test. This project is for education and demos.

## Signature features

- **Security score (0–100)** — Aggregates findings across session checks.
- **Explain mode** — Beginner vs advanced copy via `/api/explain`.
- **PDF report** — Download from the Results panel after a scored scan.
- **Subdomain finder** — Uses public Certificate Transparency data (crt.sh).
- **Password strength** — Entropy and illustrative crack-time estimate.

## Session persistence & wizard

- **localStorage** — Scan context (`sessionContext`) is saved with the rest of the UI state so **PDFs and scoring survive a page refresh**. Use **Results → Clear scan session** to wipe saved context and score.
- **Run all checks** (`/full-scan`) — Single form: URL, password, hash, domain (subdomains + WHOIS), optional Nmap port scan. Runs steps in order and updates the combined score. Choose **Start from an empty session** to ignore previous saved scans for that run.
