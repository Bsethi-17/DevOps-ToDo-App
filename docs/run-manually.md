# Run the app manually

## Run the backend in Ubuntu WSL

Start from the repository root in Ubuntu WSL or Ubuntu. See [project setup](pre-requisites.md).

From the repository root, start a local PostgreSQL instance and initialize the
schema. The example credentials are for local development only. The named
volume preserves tasks when the container stops.

```bash
docker run --name todo-db --rm -d \
  -e POSTGRES_DB=todo -e POSTGRES_PASSWORD=todo-dev-password \
  -p 127.0.0.1:5433:5432 -v todo-db-data:/var/lib/postgresql/data postgres:17

# Wait until PostgreSQL is accepting connections.
docker exec todo-db pg_isready -h 127.0.0.1 -U postgres -d todo
docker exec -i todo-db psql -v ON_ERROR_STOP=1 -U postgres -d todo < database/init.sql

python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r backend/requirements.txt
export DATABASE_URL=postgresql://postgres:todo-dev-password@127.0.0.1:5433/todo
python -m flask --app backend.app run
```

## Run the frontend

Keep the backend running and open another Ubuntu terminal at the repository root.

```bash
source .venv/bin/activate
python -m pip install -r frontend/requirements.txt
export BACKEND_URL=http://127.0.0.1:5000
python -m flask --app frontend.app run --port 8000
```

Open [My tasks](http://localhost:8000). The frontend sends task changes to the
backend over HTTP, and PostgreSQL stores the result. The frontend process has
its own liveness endpoint at `/healthz`.

## API

| Method | Path | Behavior |
| --- | --- | --- |
| GET | `/healthz` | Checks that Flask is running |
| GET | `/readyz` | Checks that the task table is accessible |
| GET | `/tasks` | Lists tasks in creation order |
| POST | `/tasks` | Creates a task from `{"title":"Deploy the app"}` |
| PATCH | `/tasks/<id>` | Sets completion using `{"completed":true}` or `false` |
| DELETE | `/tasks/<id>` | Deletes a task |

## Verify the backend

Open another terminal at the repository root. Check readiness and run the
integration test against the local PostgreSQL instance:

```bash
curl --fail http://127.0.0.1:5000/readyz
source .venv/bin/activate
TEST_DATABASE_URL=postgresql://postgres:todo-dev-password@127.0.0.1:5433/todo \
  python -m unittest -v backend.test_app
```

The integration test creates and removes an isolated schema. The test database
user needs permission to create schemas.
