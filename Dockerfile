# Base: Official TensorFlow GPU + Jupyter image (Python 3.11, TF 2.x, CUDA 12)
FROM tensorflow/tensorflow:2.21.0-gpu-jupyter

# Install TF GPU plugin packages (cuDNN 9, cuBLAS, etc.) + assignment dependencies.
# "tensorflow[and-cuda]" pulls in all nvidia-* Python packages that TF 2.17+ requires
# for GPU support instead of relying on system CUDA libraries alone.
RUN pip install --no-cache-dir \
    "tensorflow[and-cuda]" \
    keras-tuner \
    imbalanced-learn \
    seaborn \
    pandas \
    scikit-learn

# Fix library discovery: CDI mounts host libcuda to /usr/lib but TF's default
# LD_LIBRARY_PATH only includes /usr/local/nvidia/lib{64} (injected by legacy mode).
# Adding /usr/lib ensures the real libcuda.so.1 is found before the stub at
# /usr/local/cuda/lib64/stubs/libcuda.so.1 which causes cuInit to fail.
ENV LD_LIBRARY_PATH=/usr/lib:/usr/lib/x86_64-linux-gnu:/usr/local/nvidia/lib:/usr/local/nvidia/lib64

# Set working directory inside the container
WORKDIR /tf/work

# Expose Jupyter port
EXPOSE 8888
