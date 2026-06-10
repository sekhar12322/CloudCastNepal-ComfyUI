# ComfyUI Docker image (NVIDIA GPU by default)
#
# Build:
#   docker build -t comfyui .
#
# CPU-only build:
#   docker build --build-arg DEVICE=cpu -t comfyui .

ARG PYTHON_VERSION=3.12
FROM python:${PYTHON_VERSION}-slim-bookworm

ARG DEVICE=cuda
ARG PYTORCH_CUDA_INDEX=https://download.pytorch.org/whl/cu130

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    HF_HUB_DISABLE_TELEMETRY=1 \
    DO_NOT_TRACK=1

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    ffmpeg \
    libgl1 \
    libglib2.0-0 \
    libgomp1 \
    && rm -rf /var/lib/apt/lists/*

# Install PyTorch in a separate layer for better caching.
RUN if [ "$DEVICE" = "cuda" ]; then \
      pip install torch torchvision torchaudio --extra-index-url "${PYTORCH_CUDA_INDEX}"; \
    else \
      pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cpu; \
    fi

COPY requirements.txt manager_requirements.txt ./
RUN pip install -r requirements.txt \
    && pip install -r manager_requirements.txt

COPY . .

RUN mkdir -p \
    models/checkpoints \
    models/vae \
    models/loras \
    models/controlnet \
    models/embeddings \
    models/upscale_models \
    models/clip_vision \
    models/diffusion_models \
    models/text_encoders \
    input \
    output \
    custom_nodes \
    user

EXPOSE 8188

HEALTHCHECK --interval=30s --timeout=10s --start-period=180s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8188/system_stats', timeout=5)"

CMD ["python", "main.py", "--listen", "0.0.0.0", "--port", "8188"]
