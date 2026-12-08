# RetailFlow – dbt Analytics Engineering Project

RetailFlow is an e-commerce analytics project built with dbt and PostgreSQL.

The repository contains two independent runtimes:

1. The dbt project in `retailflow_analystics/` (the spelling is intentional).
2. A local, production-minded Airflow 3 environment that orchestrates the dbt
   project.

## Project Goals

- Transform raw e-commerce data into analytics-ready models.
- Build reusable and maintainable SQL transformations.
- Implement data quality tests.
- Document models and data lineage.
- Practice incremental models and production-oriented workflows.
- Orchestrate the dbt project with Airflow without mixing business data and
  orchestration metadata.

## Architecture

```mermaid
flowchart LR
    Browser[Browser<br/>localhost:8081] -->|HTTP| API[Airflow API Server<br/>airflow-api-server:8080]

    subgraph Docker["Docker network: retailflow-network"]
        API
        SCH[Airflow Scheduler]
        DAGP[Airflow DAG Processor]
        TRG[Airflow Triggerer]
        INIT[airflow-init<br/>airflow db migrate]

        META[(Airflow metadata DB<br/>airflow-db:5432<br/>volume: airflow_metadata_data)]
        PG[(RetailFlow PostgreSQL<br/>postgres:5432 / host:5433<br/>volume: postgres_data)]

        DAGS[(airflow/dags)]
        DBT[dbt virtualenv<br/>/home/airflow/dbt-venv]
        SCHEMA[(analytics_airflow schema)]

        API --> META
        SCH --> META
        DAGP --> META
        TRG --> META
        INIT --> META

        SCH -->|Execution API| API
        DAGP -->|parse| DAGS
        SCH -->|BashOperator| DBT
        DBT -->|read raw + write models/tests| PG
        DBT --> SCHEMA
    end
```

### The three environments (do not confuse them)

| Environment | Purpose | Location | Persistence |
|---|---|---|---|
| RetailFlow PostgreSQL | Business data and dbt models | `postgres` service, `retailflow-postgres`, host `5433` → container `5432` | `postgres_data` volume |
| Airflow metadata PostgreSQL | Airflow DAGs, runs, tasks, users, connections | `airflow-db` service, internal `5432` only | `airflow_metadata_data` volume |
| dbt execution environment | Runs dbt without touching Airflow's Python dependencies | `/home/airflow/dbt-venv` inside `retailflow-airflow:3.3.2` | Baked into the image |

Airflow connects to the RetailFlow database as `postgres:5432` on the shared
Docker network. It never uses `localhost:5433`; that address only exists on the
host.

dbt is installed in an isolated virtual environment because dbt and Airflow have
conflicting dependency constraints. Airflow's own dependencies stay untouched.

## Technology Stack

- PostgreSQL (RetailFlow business DB and Airflow metadata DB)
- dbt Core 1.12.8 with dbt-postgres 1.11.0
- Apache Airflow 3.3.2 (`apache/airflow:3.3.2-python3.12`)
- Python 3.12 (inside containers)
- Docker Engine + Docker Compose
- GitHub Actions CI for dbt

## Repository Layout

```text
.
├── airflow/
│   ├── Dockerfile                 # Airflow image + isolated dbt venv
│   ├── requirements.txt           # dbt versions (documentation / build reference)
│   ├── dags/retailflow_dag.py     # Airflow DAG
│   ├── dbt/profiles/profiles.yml  # Airflow-only dbt profile (env-var based)
│   ├── config/                    # persisted generated Airflow credentials
│   ├── logs/                      # Airflow task logs (gitignored)
│   └── plugins/
├── retailflow_analystics/         # dbt project (do not rename)
├── sql/                           # raw table DDL and sample data
├── docker-compose.yml             # RetailFlow PostgreSQL
├── docker-compose.airflow.yml     # Airflow stack
├── .env.example                   # safe placeholders, committed
└── .env                           # real secrets, never committed
```

## Requirements

- Docker Engine and Docker Compose v2+ (the project is tested with Docker
  29.9.3 and Compose v5.4.0).
- At least 8 GiB of free RAM is recommended (the Airflow image is large).
- The existing shared Docker network `retailflow-network`.
- A populated `raw` schema in the RetailFlow database (`sql/01_create_raw_tables.sql`
  and `sql/02_load_sample_data.sql` for a fresh local environment).
- No host dbt installation is required to run the Airflow pipeline.

## Environment Configuration

Create the local environment file and fill in real values:

```bash
cp .env.example .env
```

Required variable groups:

- `POSTGRES_*`: RetailFlow business database credentials.
- `DBT_*`: dbt connection and schema settings.
- `AIRFLOW_DB_*`: Airflow metadata database credentials.
- `AIRFLOW_FERNET_KEY`, `AIRFLOW_API_SECRET_KEY`, `AIRFLOW_JWT_SECRET`: Airflow
  security keys.

Generate the Airflow security values with a local tool, for example:

```bash
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
openssl rand -hex 32   # API secret key
openssl rand -hex 32   # JWT secret
```

Never commit `.env`. The committed `.env.example` must contain placeholders
only.

`AIRFLOW_UID` is informational. The Airflow image runs as its built-in
`airflow` user, UID `50000`, GID `0`. Do **not** add a Compose `user:` override:
Airflow is installed in `/home/airflow/.local`, and running as an arbitrary UID
with a different `HOME` makes Python unable to import Airflow.

`DBT_HOST` and `DBT_PORT` in `.env` describe host-side dbt usage. Inside the
Airflow Compose file they are explicitly overridden:

```yaml
DBT_HOST: postgres
DBT_PORT: "5432"
DBT_SCHEMA: analytics_airflow
```

## Airflow Image Build

The Airflow image is custom-built to add the isolated dbt virtual environment:

```bash
docker compose -f docker-compose.airflow.yml build
```

Verify the image without starting Airflow:

```bash
docker run --rm \
  --entrypoint /home/airflow/dbt-venv/bin/dbt \
  retailflow-airflow:3.3.2 --version
```

Expected: dbt Core 1.12.8 and postgres adapter 1.11.0.

## Startup

### 1. Ensure the shared network exists

The RetailFlow PostgreSQL service already attaches to `retailflow-network`.

```bash
docker network inspect retailflow-network >/dev/null 2>&1 || \
  docker network create retailflow-network
```

### 2. Start the RetailFlow business database

```bash
docker compose up -d postgres
docker compose ps postgres
```

The container is `retailflow-postgres` and is published on host port `5433`.

### 3. Start the Airflow stack

```bash
docker compose -f docker-compose.airflow.yml up -d
```

This starts `airflow-db`, runs `airflow-init` (`airflow db migrate`), then starts
the API server, scheduler, DAG processor, and triggerer. Metadata migrations are
idempotent.

Check the stack:

```bash
docker compose -f docker-compose.airflow.yml ps
```

All Airflow services should show `healthy`; `airflow-init` should show
`Exited (0)`.

### 4. Open the UI

```text
http://localhost:8081
```

The API server is bound to `127.0.0.1` only, so it is not exposed to the local
network.

## Authentication

The local environment uses Airflow's `SimpleAuthManager`:

- Username: `admin`
- Role: `admin`
- Password: generated on first API server start and stored in:

```text
airflow/config/simple_auth_manager_passwords.json.generated
```

Read it locally with your normal file access. The generated file is ignored by
Git. Airflow also prints the generated password once to the API server startup
logs on first initialization.

`SimpleAuthManager` is a development-only auth manager: it stores passwords in
plaintext and is not suitable for production. This stack is intentionally bound
to localhost.

If you need to rotate the password, stop the API server, remove the generated
file, and start the API server again:

```bash
docker compose -f docker-compose.airflow.yml stop airflow-api-server
rm -f airflow/config/simple_auth_manager_passwords.json.generated
docker compose -f docker-compose.airflow.yml up -d airflow-api-server
```

> This is the only credential file that should be deleted. Never delete
> Docker volumes.

## dbt from Airflow

Airflow uses a dedicated profile:

```text
airflow/dbt/profiles/profiles.yml
```

The profile reads every credential from environment variables and has no
secrets. It connects to `postgres:5432` and uses the `analytics_airflow` schema
by default.

Run dbt commands inside the Airflow container:

```bash
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server \
  bash -lc 'cd /opt/airflow/dbt/retailflow_analystics && \
  /home/airflow/dbt-venv/bin/dbt debug \
  --profiles-dir /opt/airflow/dbt/profiles'
```

Other verified commands:

```bash
/home/airflow/dbt-venv/bin/dbt deps   --profiles-dir /opt/airflow/dbt/profiles
/home/airflow/dbt-venv/bin/dbt parse  --profiles-dir /opt/airflow/dbt/profiles
/home/airflow/dbt-venv/bin/dbt source freshness --profiles-dir /opt/airflow/dbt/profiles
/home/airflow/dbt-venv/bin/dbt build  --profiles-dir /opt/airflow/dbt/profiles
```

`dbt source freshness` currently reports "Nothing to do" because the sources do
not define freshness thresholds yet. It exits successfully. Add `freshness:`
blocks to `models/staging/sources.yml` when the raw ingestion timestamps are
available.

The project is mounted read-write because dbt writes `target/`, `logs/`, and
`dbt_packages/`. Those paths are ignored by Git. On a native Linux filesystem,
make them writable for UID `50000` if needed; on the current Fuseblk workspace
they are already writable.

## Airflow DAG

DAG file:

```text
airflow/dags/retailflow_dag.py
```

DAG ID: `retailflow_dbt_pipeline`.

Task graph:

```text
validate_dbt_environment
        ↓
    dbt_deps
        ↓
dbt_source_freshness
        ↓
    dbt_build
        ↓
     dbt_test
```

The DAG is created **paused** and has `schedule=None`. It never runs on a
schedule. To run it manually:

```bash
# 1. Unpause (schedule=None means this does not create automatic runs)
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server \
  airflow dags unpause retailflow_dbt_pipeline

# 2. Trigger a manual run
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server \
  airflow dags trigger retailflow_dbt_pipeline
```

In Airflow 3, a manual run created while the DAG is paused stays `queued`; it
does not execute until the DAG is unpaused. Once you have finished testing, pause
it again:

```bash
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server \
  airflow dags pause retailflow_dbt_pipeline
```

The same actions are available in the UI with the pause toggle and the
**Trigger** button.

The DAG writes only to `analytics_airflow`. It reads the `raw` schema and does
not write to `analytics_dev`, `analytics_prod`, or `raw`.

## Inspecting Runs and Logs

List DAGs and runs:

```bash
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server airflow dags list
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server \
  airflow dags list-runs retailflow_dbt_pipeline -o plain
```

Inspect the tasks of a run:

```bash
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server \
  airflow tasks states-for-dag-run retailflow_dbt_pipeline <run_id>
```

Task logs are written under:

```text
airflow/logs/dag_id=retailflow_dbt_pipeline/run_id=<run_id>/task_id=<task_id>/
```

Service logs:

```bash
docker compose -f docker-compose.airflow.yml logs -f airflow-scheduler
docker compose -f docker-compose.airflow.yml logs -f airflow-api-server
```

dbt's own log:

```text
retailflow_analystics/logs/dbt.log
```

The dbt CLI output is also captured in the corresponding Airflow task log.

## Stopping Safely

Stop Airflow containers while keeping the stacks defined:

```bash
docker compose -f docker-compose.airflow.yml stop
```

Or remove the Airflow containers but keep both named volumes:

```bash
docker compose -f docker-compose.airflow.yml down
```

Stop the business database separately if needed:

```bash
docker compose stop postgres
```

**Never run `docker compose down -v`.** It would delete volumes. Never delete or
prune `postgres_data`, and never run `--remove-orphans` on
`docker-compose.airflow.yml`: `retailflow-postgres` intentionally belongs to the
other Compose project.

## Troubleshooting

### `ModuleNotFoundError: No module named 'airflow'`

Root cause: the container is running as a different UID than the image's
`airflow` user, so Python cannot find the user-site installation.

- The image default user is `airflow` / UID `50000`.
- Airflow lives in `/home/airflow/.local`.
- Remove any `user: "${AIRFLOW_UID}:0"` override from the Compose file.
- Verify with:

```bash
docker run --rm --entrypoint /bin/bash retailflow-airflow:3.3.2 -lc 'id; airflow version'
```

### Tasks fail with `httpx.ConnectError: [Errno 111] Connection refused`

Airflow 3 runs tasks through the Execution API. Every component must reach the
API server by service name, not `localhost`:

```yaml
AIRFLOW__API__BASE_URL: http://localhost:8081
AIRFLOW__CORE__EXECUTION_API_SERVER_URL: http://airflow-api-server:8080/execution/
```

### dbt cannot connect to PostgreSQL

Inside Docker, `localhost:5433` points at the Airflow container itself. Use the
shared network address:

```text
host: postgres
port: 5432
```

The Airflow Compose file already overrides `DBT_HOST` and `DBT_PORT`. Verify with
`dbt debug` from the Airflow container.

### Permission errors on mounted directories

Airflow runs as UID `50000` and dbt writes into the mounted project. On a native
Linux host:

```bash
sudo chown -R 50000:0 airflow/logs airflow/config airflow/dbt
sudo chown -R 50000:0 retailflow_analystics/target \
  retailflow_analystics/logs retailflow_analystics/dbt_packages
```

Never chown or delete the RetailFlow PostgreSQL volume.

### DAG is not discovered

- Check for import errors:

```bash
docker compose -f docker-compose.airflow.yml exec -T airflow-api-server \
  airflow dags list-import-errors
```

- The DAG processor checks for new files every 300 seconds. Restart it to pick
  up a new DAG immediately:

```bash
docker compose -f docker-compose.airflow.yml restart airflow-dag-processor
```

### Cannot log in

Read `airflow/config/simple_auth_manager_passwords.json.generated`. If the file
is missing, the API server will generate it on the next start and print the
password once to its logs.

### Airflow metadata looks reset

The metadata volume is `airflow_metadata_data`, owned by the Airflow Compose
project. Do not run Airflow Compose with `--remove-orphans`, and never delete the
volume. `airflow db migrate` is safe to re-run and does not remove DAG or run
history.

## CI

The existing GitHub Actions workflow (`.github/workflows/dbt-ci.yml`) installs
dbt, loads the raw sample data into a CI PostgreSQL service, and runs
`dbt build`. Airflow is not part of CI; the Airflow stack is for local
orchestration and verification.
