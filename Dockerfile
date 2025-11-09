################################################################################
# Multi-stage Dockerfile (Poetry-only, no requirements.txt)
# - Builder creates an in-project virtualenv (.venv) using Poetry
# - Runtime copies the .venv into the final image and runs the app as non-root
# - Includes Microsoft ODBC Driver 18 install steps (builder + runtime)
################################################################################

FROM python:3.11-slim AS builder

# Set working directory for builder
WORKDIR /build

# Prevent Python from writing pyc files and buffering stdout/stderr
ENV PYTHONDONTWRITEBYTECODE=1 \
		PYTHONUNBUFFERED=1 \
		POETRY_VERSION=1.8.5 \
		POETRY_HOME="/opt/poetry" \
		POETRY_NO_INTERACTION=1 \
		POETRY_VIRTUALENVS_IN_PROJECT=true \
		POETRY_VIRTUALENVS_CREATE=true \
		POETRY_CACHE_DIR=/tmp/poetry_cache

# Install build dependencies
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
		curl \
		gnupg \
		apt-transport-https \
		ca-certificates \
		build-essential \
		unixodbc-dev \
 && rm -rf /var/lib/apt/lists/*

# Install Microsoft ODBC Driver 18 for SQL Server (builder stage)
RUN curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor -o /usr/share/keyrings/microsoft-prod.gpg \
 && echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/microsoft-prod.gpg] https://packages.microsoft.com/debian/12/prod bookworm main" > /etc/apt/sources.list.d/mssql-release.list \
 && apt-get update \
 && ACCEPT_EULA=Y apt-get install -y --no-install-recommends msodbcsql18 \
 && rm -rf /var/lib/apt/lists/*

# Install Poetry (official installer)
RUN curl -sSL https://install.python-poetry.org | python3 - \
 && ln -s /opt/poetry/bin/poetry /usr/local/bin/poetry

# Copy dependency metadata only (speeds up rebuilds)
COPY pyproject.toml poetry.lock* ./

# Install only main (production) dependencies into an in-project virtualenv (.venv)
# --no-interaction / --no-ansi for non-interactive builds
RUN poetry install --no-root --no-dev --no-interaction --no-ansi \
 && rm -rf $POETRY_CACHE_DIR

# Copy the rest of the application sources
COPY . .

# Optional: run a lightweight sanity check (e.g., import modules) - skipped for speed

################################################################################
# Runtime image: minimal, runs as non-root and uses the venv created in builder
################################################################################
FROM python:3.11-slim AS runtime

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
		PYTHONUNBUFFERED=1 \
		VIRTUAL_ENV=/build/.venv \
		PATH="/build/.venv/bin:$PATH"

# Install only runtime system dependencies
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
		curl \
		gnupg \
		apt-transport-https \
		ca-certificates \
		unixodbc \
 && rm -rf /var/lib/apt/lists/*

# Install Microsoft ODBC Driver 18 (runtime)
RUN curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor -o /usr/share/keyrings/microsoft-prod.gpg \
 && echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/microsoft-prod.gpg] https://packages.microsoft.com/debian/12/prod bookworm main" > /etc/apt/sources.list.d/mssql-release.list \
 && apt-get update \
 && ACCEPT_EULA=Y apt-get install -y --no-install-recommends msodbcsql18 \
 && rm -rf /var/lib/apt/lists/*

# Create a non-root user and group (explicit UID/GID for reproducibility)
RUN groupadd -r -g 1000 appuser \
 && useradd -r -u 1000 -g appuser -d /home/appuser -m -s /sbin/nologin appuser \
 && chown -R appuser:appuser /app

# Copy the in-project virtualenv created by Poetry in the builder
# (this keeps runtime image free of build tools and Poetry)
COPY --from=builder /build/.venv /build/.venv

# Copy application code and set ownership to non-root user
COPY --from=builder --chown=appuser:appuser /build /app

# Ensure venv is owned by the runtime user
RUN chown -R appuser:appuser /build/.venv

# Switch to non-root user
USER appuser

# Expose app port
EXPOSE 8000

# Basic healthcheck (adjust path if you have a dedicated health endpoint)
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
	CMD curl -f http://localhost:8000/ || exit 1

# Production command (do NOT use --reload)
# The project entrypoint in this repo is `main:app` (FastAPI)
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]