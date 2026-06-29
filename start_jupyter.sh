#!/bin/bash
# Run this script to start the GPU-enabled Jupyter environment
# Prerequisites: nvidia-container-toolkit installed and Docker restarted

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Starting GPU Jupyter environment..."
echo "Project directory: $PROJECT_DIR"
echo ""

docker run -it --rm \
  --runtime=nvidia \
  --gpus all \
  -p 8888:8888 \
  -v "$PROJECT_DIR":/tf/work \
  -w /tf/work \
  odl-jupyter \
  bash -c "jupyter notebook --ip=0.0.0.0 --port=8888 --no-browser --allow-root --notebook-dir=/tf/work"
