#!/bin/bash
# Run this script to clean up old images/containers and build the project image fresh.
# Safe to rerun at any time.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "================================================"
echo " ODL Match-Fixing Detection — Docker Setup"
echo "================================================"
echo ""

# ── Step 1: Stop and remove old container ────────────────────────────────────
echo "=== Step 1: Remove old container (odl-jupyter-gpu) ==="
if docker ps -a --format '{{.Names}}' | grep -q '^odl-jupyter-gpu$'; then
    docker stop odl-jupyter-gpu 2>/dev/null || true
    docker rm odl-jupyter-gpu
    echo "Removed container: odl-jupyter-gpu"
else
    echo "No existing container found — skipping"
fi
echo ""

# ── Step 2: Remove old committed image ───────────────────────────────────────
echo "=== Step 2: Remove old odl-jupyter image ==="
if docker images --format '{{.Repository}}:{{.Tag}}' | grep -q '^odl-jupyter:latest$'; then
    docker rmi odl-jupyter:latest
    echo "Removed image: odl-jupyter:latest"
else
    echo "No existing odl-jupyter image found — skipping"
fi
echo ""

# ── Step 3: Remove stale TF base images ──────────────────────────────────────
echo "=== Step 3: Remove old TF base images (reclaim ~15 GB) ==="
for img in \
    "tensorflow/tensorflow:latest-gpu" \
    "tensorflow/tensorflow:latest-gpu-jupyter"; do
    if docker images --format '{{.Repository}}:{{.Tag}}' | grep -q "^${img}$"; then
        docker rmi "$img"
        echo "Removed: $img"
    else
        echo "Not found (already gone): $img"
    fi
done
echo ""

# ── Step 4: Build new image from Dockerfile ───────────────────────────────────
echo "=== Step 4: Build odl-jupyter:latest from Dockerfile ==="
echo "Base image: tensorflow/tensorflow:2.21.0-gpu-jupyter"
echo "This will take 10–15 min on first run (downloads base + pip packages)."
echo "Subsequent rebuilds are fast due to Docker layer caching."
echo ""
docker build -t odl-jupyter:latest "$SCRIPT_DIR"
echo ""
echo "Build complete."
echo ""

# ── Step 5: GPU smoke test ────────────────────────────────────────────────────
echo "=== Step 5: GPU smoke test ==="
RESULT=$(docker run --rm \
    --runtime=nvidia \
    --gpus all \
    odl-jupyter:latest \
    python3 -c "
import tensorflow as tf
gpus = tf.config.list_physical_devices('GPU')
print('TF:', tf.__version__)
print('GPUs:', gpus)
print('STATUS:', 'GPU OK' if gpus else 'NO GPU DETECTED')
" 2>&1 | grep -E "TF:|GPUs:|STATUS:")

echo "$RESULT"
echo ""

if echo "$RESULT" | grep -q "GPU OK"; then
    echo "================================================"
    echo " Setup complete! GPU is working."
    echo " Run:  bash start_jupyter.sh"
    echo "================================================"
else
    echo "================================================"
    echo " WARNING: GPU not detected. Check the output above."
    echo "================================================"
    exit 1
fi
