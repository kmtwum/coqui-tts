FROM nvidia/cuda:12.8.1-base-ubuntu24.04

# Install OS dependencies:
RUN apt-get update && apt-get upgrade -y
RUN apt-get install -y --no-install-recommends \
    ffmpeg \
    gcc g++ make python3 python3-dev python3-pip \
    espeak-ng libsndfile1-dev libc-dev \
    git vim && \
  rm -rf /var/lib/apt/lists/*

# Install uv
COPY --from=ghcr.io/astral-sh/uv:0.8.15 /uv /uvx /bin/
ENV UV_NO_CACHE=1 \
    UV_TORCH_BACKEND=auto

RUN uv venv /opt/venv
ENV VIRTUAL_ENV=/opt/venv PATH="/opt/venv/bin:$PATH"

# Clone coqui-ai TTS repo
RUN git clone -b optimal https://github.com/kmtwum/coqui-tts /tmp/coqui-tts

WORKDIR /tmp/coqui-tts

# Install TTS dependencies
RUN uv pip install -r pyproject.toml --extra all
RUN uv pip install -e .

# Install FastAPI dependencies
RUN uv pip install deepspeed==0.10.3 fastapi pydub nltk python-multipart uvicorn spacy[ja]

# Set up application directory
WORKDIR /app
RUN cp -r /tmp/coqui-tts/* /app/

# Copy our main.py
COPY main.py /app/

# Create output directories
RUN mkdir -p /app/voice && \
    mkdir -p /app/output

# Set environment variables for better audio handling
ENV PYTHONUNBUFFERED=1
ENV CUDA_LAUNCH_BLOCKING=1

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]