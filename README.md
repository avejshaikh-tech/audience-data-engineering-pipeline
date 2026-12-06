# Audience Data Engineering Pipeline

A hands-on ETL project that validates audience event CSV data, loads accepted events into PostgreSQL staging, and builds user/event-type dimensions and an audience-events fact table.

## Tech stack
Python, Pandas, PostgreSQL, psycopg2, python-dotenv, pytest, Python logging.

## Pipeline flow
`data/raw/audience_events.csv` → `src/ingest.py` (validate and deduplicate) → `data/processed/` (valid and rejected CSVs) → `src/load.py` (PostgreSQL staging) → `src/transform.py` (dimensions and fact table). `run_pipeline.py` runs the steps in sequence.
## Pipeline Architecture

![Audience Data Engineering Pipeline](Audience%20Data%20Engineering%20Pipeline.png)

## Data-quality checks
- Required `user_id` is present
- `event_type` is one of `page_view`, `click`, `video_play`
- `event_timestamp` matches `YYYY-MM-DD HH:MM:SS`
- Duplicate `event_id` values are removed from accepted events

Sample dataset: **14 input rows, 10 accepted rows, 4 rejected rows (including 1 duplicate)**.

## Local setup
1. Install Python and PostgreSQL. Create a database (e.g., `company_db`).
2. Create a virtual environment and activate it.
3. Install dependencies: `pip install -r requirements.txt`
4. Create tables: `psql -U postgres -d company_db -f sql/schema.sql`
5. Copy `.env.example` to `.env` and set your **local** PostgreSQL credentials. Never commit `.env`.
6. Run: `python run_pipeline.py`
7. Test the processed sample files: `python -m pytest -q`

## Rerun behavior
The staging, dimension and fact inserts use `ON CONFLICT DO NOTHING` with unique/primary keys to avoid inserting the same keys twice. This does **not** update changed records; it is not an UPSERT implementation.

## Notes
- This is a learning project built with production-style practices. It is not a production system.
- The SQL schema was added for repository reproducibility and should be verified against your local PostgreSQL schema before using an existing database.
- Unit tests cover the validation rules. The CI integration job runs the full pipeline against a temporary PostgreSQL database.
- The provided CSV data is sample event data. Do not upload proprietary customer or employer data.

## Run with Docker
1. Copy `.env.example` to `.env` and set a local password.
2. Run `docker compose up --build --abort-on-container-exit --exit-code-from pipeline`.
3. Remove containers and the database volume with `docker compose down -v`.

## CI pipeline (GitHub Actions)
Lint and unit tests → integration test with PostgreSQL → monitoring stack test → Docker build → Trivy scan → publish to GitHub Container Registry (pushes to `main` only).

## DevOps architecture
```
pull request -> CI: Terraform validate, lint, tests, database test, image build and scan
manual deploy -> approval -> OIDC login -> ECR -> SSM -> EC2 (pipeline + PostgreSQL containers) -> CloudWatch logs

manual maintenance -> approval -> OIDC login -> SSM -> Ansible on EC2 (patch, restart, data refresh)
weekly systemd timer on EC2 -> Ansible patch run (reboots only when needed)

CloudWatch alarms (status, CPU, memory, disk, pipeline errors) -> SNS -> email
node-exporter -> Prometheus -> Alertmanager -> SNS -> email
Grafana reads Prometheus and CloudWatch (access through SSM port forwarding)
```
See [setup](docs/SETUP.md) and the [runbook](docs/RUNBOOK.md).

## Server automation (Ansible)
`ansible/site.yml` runs on the server through SSM, so no SSH port is opened. Each role has a tag:

| Tag | Role | What it does |
|---|---|---|
| `baseline` | `baseline` | Installs Docker, chrony and dnf plugins, caps journald at 200 MB, installs a weekly patch timer |
| `patch` | `patching` | Checks free disk space, applies OS updates, reboots only when needed and allowed, logs the run |
| `restart` | `services` | Restarts the database and monitoring containers in order and waits for health checks |
| `refresh` | `data_refresh` | Backs up PostgreSQL, reloads data with the deployed image, checks row counts, keeps 7 backups |

Run it from **Actions > Server maintenance (Ansible)**. CI lints the playbooks and dry-runs patching on Amazon Linux 2023.

## Known limitations
- One server and a database container on its root disk: no high availability.
- Local Terraform state.
- Each deployment runs the batch pipeline once; there is no scheduler for the pipeline itself.
- Ansible manages one server through a local connection; more servers would need an SSM-based inventory.
- Monitoring runs on the same server it watches; if the server fails, only the CloudWatch alarms can report it.
- Containers on the server can use the instance role (needed for Alertmanager and Grafana).

