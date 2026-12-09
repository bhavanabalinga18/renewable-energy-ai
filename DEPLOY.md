# One-link deployment (Render, ~5 minutes, no local installs for users)
1. Push this folder to a GitHub repo.
2. Render dashboard -> New -> Blueprint -> select the repo (reads `render.yaml`). Render builds the Docker image itself.
3. Open the URL Render gives you (https://<name>.onrender.com). Users only need a browser.
Notes: keep ONE instance (background jobs and SQLite are in-process). The persistent disk holds artifacts/ (runs, models, DB).
Uploaded datasets live in data/raw: add a second disk or set DATABASE_URL/paths to persistent storage for production.
Not implemented: login, rate limiting, offline AI. Put Cloudflare/Render access rules in front until added.
Update: push to GitHub; autoDeploy rebuilds. Backup: download the disk snapshot from the Render dashboard.
Other hosts: Railway/Fly/Cloud Run can run the same Dockerfile (listens on $PORT).
