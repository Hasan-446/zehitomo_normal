# zehitomo_normal

Hardcoded Zehitomo contractor scraper (Playwright / Camoufox + optional Chrome for Google).

## Quick start

### Docker

Install Docker with the Compose plugin, then run from the project directory:

```bash
docker compose up --build -d
docker compose logs -f
```

#### Show the browser directly on a Linux desktop (X11)

From a terminal in your local graphical session, with `xauth` installed, run:

```bash
./scripts/start_x11.sh
docker compose exec scrape python hardcoded/login_camoufox.py PROFILE_NAME
```

Camoufox opens on your desktop. Log in to Zehitomo and Google, then press Enter in the terminal to save the profile. The script passes an X11 authorization cookie to the container; it does not disable access control for the whole display. It works with X11 and XWayland when the Docker daemon can access the host X11 socket and cookie file. Docker Desktop or remote daemons may not support sharing that socket; in that case use the VNC method below. To use a different UI port, run `UI_HOST_PORT=18765 ./scripts/start_x11.sh`.

Open http://127.0.0.1:8765. The container starts the UI and its virtual display automatically. The image includes Chrome and attempts to download Camoufox during the build. If GitHub rate-limits that download, the scraper retries it on first use; set `GITHUB_TOKEN` in `.env` if needed, or run `docker compose exec scrape python -m camoufox fetch`. The browser cache persists in a Docker volume. Building requires internet access. Compose uses linux/amd64 because Google Chrome's Linux package is amd64-only.

If either host port is occupied, set `UI_HOST_PORT` or `VNC_HOST_PORT` in `.env` (or in the shell) and use that port when connecting.

The project directory is mounted at `/app`, so profiles, configuration, uploads, logs, and results persist on the host. An optional `.env` provides application settings and credentials; keep secrets out of version control. Existing browser profiles may need a fresh login when moved between machines or operating systems.

#### Log in with VNC

Start the container with VNC enabled. This example uses host ports 15901 for VNC and 18766 for the UI; you can change them if they are in use:

```bash
VNC=1 VNC_HOST_PORT=15901 UI_HOST_PORT=18766 docker compose up --build -d
```

Open a VNC viewer and connect to `127.0.0.1:15901`. In a terminal, launch Camoufox using your profile name:

```bash
docker compose exec scrape python hardcoded/login_camoufox.py PROFILE_NAME
```

Log in to Zehitomo and Google in the browser shown in the VNC viewer. Return to the terminal and press Enter to close the browser and save the profile under `profiles/PROFILE_NAME_camoufox/`. The UI is available at http://127.0.0.1:18766.

Set `VNC_PASSWORD` in `.env` before starting the container to protect the VNC connection. Without it, VNC has no password. Both ports are bound to the host loopback interface. If Docker runs on a remote server, forward the ports from your local machine and keep the SSH session open:

```bash
ssh -L 15901:localhost:15901 -L 18766:localhost:18766 USER@SERVER
```

Then connect the VNC viewer to `127.0.0.1:15901` and open the UI at http://127.0.0.1:18766 on your local machine. Stop the stack with `docker compose down`; this preserves the mounted project files.

### Local Python

```bash
pip install -r requirements.txt
python -m camoufox fetch   # once, for Camoufox browser binary

python hardcoded/login_camoufox.py hasan2
python combination_creation/ui_server.py   # http://127.0.0.1:8765
```

Or batch via rotate config:

```bash
./scripts/run_rotate.sh
python -m hardcoded hasan2_camoufox --service エアコンクリーニング --combination combination1 \
  --options combination_creation/Output/エアコンクリーニング_air-conditioner-cleaner.json
```

## Layout

| Path | Role |
|------|------|
| [`hardcoded/`](hardcoded/README.md) | Form flow, contractors, Google lookup, runner (`python -m hardcoded`) |
| `combination_creation/` | Options JSON UI + xlsx → JSON |
| `scripts/` | `run_rotate.sh`, `rotate_config.json`, profile rotation |
| `app/` | Shared config, models, Chrome CDP helpers (`browser.py`), sheet/drive/output |

Optional: `python login_profile.py <name>` for Chrome profiles when `google_chrome: true`.

Legacy `scripts/*` shims (`login_camoufox.py`, `explore_contractors.py`, …) call into `hardcoded/`.
