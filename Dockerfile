FROM python:3.11-slim AS builder


ENV POETRY_VERSION=1.6.1
ENV PATH=/opt/venv/bin:$PATH


WORKDIR /app


# Install build dependencies
RUN apt-get update \
&& apt-get install -y --no-install-recommends build-essential curl \
&& rm -rf /var/lib/apt/lists/*


# Install poetry (pinned) and export requirements
COPY pyproject.toml poetry.lock* /app/
RUN pip install --upgrade pip \
&& pip install --no-cache-dir "poetry==$POETRY_VERSION" \
&& poetry export -f requirements.txt --without-hashes --output requirements.txt || true


# Copy project files
COPY . /app


# Build wheels to make final image install faster/smaller
RUN pip wheel --no-cache-dir --wheel-dir /wheels -r requirements.txt


# -------- final stage --------
FROM python:3.11-slim


ENV PYTHONDONTWRITEBYTECODE=1 \
PYTHONUNBUFFERED=1


WORKDIR /app


# Create a non-root user
RUN addgroup --system appgroup && adduser --system --ingroup appgroup appuser


# Copy wheels and application
COPY --from=builder /wheels /wheels
COPY --from=builder /app /app


# Install runtime dependencies from wheels
RUN pip install --no-cache-dir /wheels/* \
&& rm -rf /wheels


# Make sure app files owned by non-root user
RUN chown -R appuser:appgroup /app
USER appuser


EXPOSE 8000


# Production command (lightweight)
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]