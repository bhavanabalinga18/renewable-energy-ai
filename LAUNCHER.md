# One-click launchers
Edit `launcher.conf` (MODE, CLOUD_URL, ports). Then:
- **Windows:** double-click `run_windows.bat`.
- **Linux:** `chmod +x run_linux.sh` once (or right-click > Properties > Allow executing), then double-click and choose "Run in Terminal" (or `./run_linux.sh`).

**Cloud mode** (`MODE=cloud`): opens `CLOUD_URL` after a reachability check. Nothing local is installed or started. `CLOUD_URL` is empty because no deployment exists yet; set it to your real https address after deploying (see DEPLOY.md).

**Local mode** (`MODE=local`, default for now): needs Python 3.10+ already installed. It starts the existing backend, which serves the prebuilt dashboard in `frontend_dist`, waits until healthy, opens the browser and stops cleanly on Ctrl+C / closing the window. If packages are missing it asks before creating `.venv` and running `pip install -r requirements.txt` (large). This is NOT zero-install: a batch file cannot supply Python or its libraries.
Logs: `logs/backend.log`. If the app is already running, the launcher just opens the browser.
