# Datapi

Datapi is a lightweight FastAPI starter project tailored for data-focused workloads. 

Key points
- FastAPI application (ASGI) ready to run with Uvicorn
- Uses Poetry for dependency and packaging management (pyproject.toml included)
- Environment variables supported via python-dotenv

Prerequisites
- Python 3.9 to 3.13 installed
- Git (optional, for cloning)
- Docker (optional, for containerized runs)

Quick start — development (Windows PowerShell)

1. Clone the repository (if you haven't already):

```powershell
git clone <repo-url> datapi
Set-Location datapi
```

2. Create and activate a virtual environment (recommended) and install dependencies.

Option A — using Poetry (preferred if you use Poetry):

```powershell
# Install Poetry if you don't have it
pip install --user poetry

# Install project dependencies from pyproject.toml
poetry install

# Start a shell with the project's virtual environment (optional)
poetry shell
```

Run the app with Poetry:

```powershell
# From the project root (or inside `poetry shell`)
poetry run uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Option B — using venv + pip (no Poetry):

```powershell
# Create virtual environment
python -m venv .venv
# Activate it
.\\.venv\\Scripts\\Activate.ps1
# Install dependencies from pyproject.toml by converting or installing individually
pip install fastapi uvicorn python-dotenv pydantic
# (If a requirements.txt is preferred, generate one from Poetry or manually create it.)

# Run the app
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Notes
- The `--reload` flag enables auto-reload for development. Remove it in production.
- The app is served by Uvicorn (ASGI). For production use, run behind a process manager or in a container.

What to expect
- Open your browser to http://127.0.0.1:8000 — you should see a JSON welcome message, for example:

```json
{"message": "Welcome to Dataraft!"}
```

API documentation (interactive)
- Swagger UI: http://127.0.0.1:8000/docs
- ReDoc: http://127.0.0.1:8000/redoc

Environment variables
- This project includes `python-dotenv` — create a `.env` file in the project root and add any configuration there (for example, PORT, DEBUG flags, DB URLs). Example:

```
# .env
PORT=8000
DEBUG=true
```

Docker
- A `Dockerfile` is included for containerized runs. Example build/run:

```powershell
docker build -t datapi:latest .
docker run -p 8000:8000 datapi:latest
```

Troubleshooting
- If Uvicorn fails to start, ensure your virtual environment is activated and that dependencies are installed.
