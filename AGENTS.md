# AGENTS.md — ODL Match-Fixing Detection Project

## Project
CT118-3-3 university assignment. Goal: detect suspicious football matches via LSTM + Autoencoder on the European Soccer Database (`database.sqlite`, ~300 MB SQLite, already present).

Target output: `match_fixing_detection.ipynb` in the project root.

---

## Critical: Do NOT use host Python

Host Python is **3.14** — TensorFlow has no wheels for it and never will. All Python work must happen inside the Docker container.

```bash
# WRONG — will fail silently or error
python3 script.py

# CORRECT — exec into the running container
docker exec odl-jupyter-gpu python3 script.py
```

---

## Docker environment

### Image
`odl-jupyter:latest` — built from `Dockerfile` using `setup_docker.sh`.  
Base image is pinned to `tensorflow/tensorflow:2.21.0-gpu-jupyter` (Python 3.11, TF 2.21, CUDA 12.3).

**To rebuild from scratch** (e.g. after pulling this repo on a new machine):
```bash
bash setup_docker.sh
```
First build takes ~10–15 min (downloads base image + pip packages). Subsequent builds are fast due to Docker layer caching.

### Start Jupyter (normal workflow)
```bash
bash start_jupyter.sh
```
Jupyter is at `http://127.0.0.1:8888` — token is printed in the terminal.  
The project directory is mounted at `/tf/work` inside the container.

### Check if already running
```bash
docker ps --filter name=odl-jupyter-gpu
```

---

## GPU quirks (hard-won — do not skip)

Three issues must all be present for GPU to work:

1. **`--runtime=nvidia` is required** in the docker run command (not just `--gpus all`).  
   Without it, Docker picks CDI mode which mounts `libcuda.so` to `/usr/lib/` but never runs the symlink hooks, so `cuInit` fails.

2. **`LD_LIBRARY_PATH` must include `/usr/lib` first.**  
   The CUDA stub `libcuda.so.1` (65 KB, at `/usr/local/cuda/lib64/stubs/`) has higher ldconfig priority than the real host driver lib (107 MB, at `/usr/lib/`). Without this, TF loads the stub and gets `cuInit UNKNOWN ERROR (34)`.  
   The committed image has this baked in via `ENV`.

3. **`tensorflow[and-cuda]` must be installed** (TF 2.17+ requirement).  
   TF 2.17+ loads cuDNN/cuBLAS as Python plugins, not system libraries. Without the `nvidia-*` Python packages, cuDNN fails with `CUDNN_STATUS_INTERNAL_ERROR` even when the `.so` files exist on disk.

**Verify GPU is working:**
```bash
docker exec odl-jupyter-gpu python3 -c "
import tensorflow as tf
print(tf.config.list_physical_devices('GPU'))
"
# Expected: [PhysicalDevice(name='/physical_device:GPU:0', device_type='GPU')]
```

---

## Installed packages (inside container)

| Package | Version |
|---|---|
| tensorflow | 2.21.0 |
| keras | 3.13.2 |
| keras-tuner | 1.4.8 |
| imbalanced-learn | 0.14.2 |
| seaborn | 0.13.2 |
| pandas | 3.0.3 |
| scikit-learn | 1.9.0 |
| nvidia-cudnn-cu12 | 9.23.2.1 |
| Python | 3.11 |
| CUDA toolkit (image) | 12.3 |
| Host driver / CUDA | 610.43.02 / 13.3 |
| GPU | NVIDIA RTX 4060 Laptop |

---

## File layout

```
odl-code/
├── database.sqlite          # European Soccer Database (~300 MB) — do not modify
├── match_fixing_detection.ipynb  # target output notebook
├── Dockerfile               # reference only — use docker commit, not docker build
├── start_jupyter.sh         # normal entry point
├── setup_docker.sh          # one-time setup (already done — do not rerun)
└── venv/                    # unused host venv — ignore
```

---

## Notebook conventions (assignment spec)

- Every code cell needs inline comments explaining each line
- Every section starts with a markdown cell explaining what and why
- All plots: titles, axis labels, legends
- Print loss/accuracy at every epoch (no silent training)
- Models: TensorFlow/Keras LSTM + Autoencoder
- Hyperparameter tuning: keras-tuner (RandomSearch or Hyperband)
- Class imbalance: SMOTE from imbalanced-learn
- Scaling: MinMaxScaler, fit on train only
- Saved model files: `best_lstm_model.h5`, `best_autoencoder_model.h5`
