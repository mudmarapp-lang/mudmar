# Project conventions

- All backend collection/list API endpoints must use server-side pagination with a bounded, validated page size and pagination metadata. Do not return unbounded collections.
- Catalog screens must load subsequent pages as the user scrolls. Do not fetch all pages upfront or paginate only by hiding already-downloaded records.
- Apply filtering and sorting on the backend before pagination, with deterministic ordering. Preserve filters on subsequent page requests.
- Keep stored place rating totals; never aggregate reviews for each catalog request.

# Production server

- Use Termius for SSH access to this project's production server, using the existing `Mudmar` connection. The observed SSH session is `root@srv1935642`; confirm the active connection before making changes.
- Public API origin: `https://api.mudmar.com`; Flutter API base URL: `https://api.mudmar.com/api/v1`.
- Laravel deployment directory: `/var/www/mudmar-laravel`. Production settings are in its `.env`; never print or commit secrets.
- Production runs with Docker Compose project `mudmar`, using `/var/www/mudmar-laravel/compose.production.yaml`.
- Services/containers: `app` (`mudmar-app-1`), `worker` (`mudmar-worker-1`), `scheduler` (`mudmar-scheduler-1`), `web` (`mudmar-web-1`), `db` (`mudmar-db-1`, PostgreSQL), and `redis` (`mudmar-redis-1`). Run Laravel Artisan commands inside the app container.
- Host Nginx configuration: `/etc/nginx/sites-available/mudmar`. The API proxies to `127.0.0.1:8080`.
- The app, worker, and scheduler load `.env` through Compose `env_file`. Environment changes require recreating affected containers; refresh Laravel's configuration cache and restart affected long-running processes as needed. Refresh the web container if its upstream address changes.
- Before production configuration changes, save a private backup under `/root/mudmar-backups`. Transfer only the required settings through Termius SFTP, and remove temporary transfer files afterward.
- AI configuration uses `OPENROUTER_API_KEY` and `OPENROUTER_MODEL` on the backend. Never embed the provider key in Flutter builds.
- These details were verified on 2026-12-14. Inspect the live configuration before relying on container names, paths, or routing for a later deployment.
