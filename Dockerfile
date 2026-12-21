# ---- Stage 1: install dependencies and get the model ----
FROM python:3.12.15-slim-trixie AS builder
WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt
ENV PYTHONPATH=/install/lib/python3.12/site-packages
COPY src/ src/
COPY data/ data/
ARG GIT_SHA=local
RUN python -m src.train.train

# ---- Stage 2: a small runtime image, no build tools, not root ----
FROM python:3.12.15-slim-trixie
LABEL org.opencontainers.image.source="https://github.com/rahafhamad610/AI381-Lab5" \
      org.opencontainers.image.title="ai381-churn" \
      org.opencontainers.image.description="AI381 Lab 5 churn API"
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 MODEL_DIR=/app/models
RUN useradd --create-home --uid 10001 app
WORKDIR /app
COPY --from=builder /install /usr/local
COPY --from=builder /build/models models/
COPY --chmod=755 src/ src/
USER 10001
EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
  CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:8000/health', timeout=2)"]
CMD ["uvicorn", "src.app.main:app", "--host", "0.0.0.0", "--port", "8000"]
