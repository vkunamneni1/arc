# A.R.C. Backend Dockerfile
# Autonomous Resilient Circuit - Energy Operating System

FROM python:3.11-slim as builder

# Install Rust for PyO3 compilation
RUN apt-get update && apt-get install -y \
    curl \
    build-essential \
    libssl-dev \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# Install Rust
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
ENV PATH="/root/.cargo/bin:${PATH}"

# Set working directory
WORKDIR /app

# Copy Rust protocol crate
COPY protocol/ /app/protocol/

# Build Rust library
WORKDIR /app/protocol
RUN cargo build --release

# Copy Python requirements
WORKDIR /app/backend
COPY backend/requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Build Python bindings
RUN pip install maturin
WORKDIR /app/protocol
RUN maturin build --release
RUN pip install target/wheels/*.whl

# Production stage
FROM python:3.11-slim

WORKDIR /app

# Copy Python environment from builder
COPY --from=builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=builder /usr/local/bin /usr/local/bin

# Copy application code
COPY backend/app /app/app

# Environment variables
ENV PYTHONPATH=/app
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# Create non-root user
RUN useradd -m -u 1000 arc && chown -R arc:arc /app
USER arc

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Run application
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
