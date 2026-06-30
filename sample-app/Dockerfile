# Multi-stage Dockerfile for sample Python Flask app
# Stage 1: Test (used by Jenkins for unit tests)
# Stage 2: Production image

# --- Test Stage ---
FROM python:3.12-slim AS test
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
RUN pip install pytest
CMD ["pytest", "tests/", "-v"]

# --- Production Stage ---
FROM python:3.12-slim AS production
WORKDIR /app

RUN adduser --disabled-password --gecos "" appuser

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

USER appuser
EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')"

CMD ["python", "app.py"]
