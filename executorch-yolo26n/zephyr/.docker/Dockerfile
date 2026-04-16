FROM ubuntu:24.04

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Allow future version bumps without reworking the Dockerfile logic.
ARG EXECUTORCH_REF=release/1.2
ARG TORCH_WHL_INDEX=https://download.pytorch.org/whl/cpu

# Install system dependencies. build-essential is required now that
# ExecuTorch is installed from source instead of only via prebuilt wheels.
RUN apt-get update && apt-get install -y     build-essential     ninja-build     git     curl     wget     unzip     rsync     ca-certificates     gnupg     python3.12     python3.12-dev     python3.12-venv     python3-pip     pkg-config     libffi-dev     libssl-dev     zlib1g-dev     libbz2-dev     libreadline-dev     libsqlite3-dev     libncurses5-dev     libncursesw5-dev     xz-utils     tk-dev     libxml2-dev     libxmlsec1-dev     liblzma-dev     vim     nano     tree     && rm -rf /var/lib/apt/lists/*

# Install current CMake from Kitware's official repository.
RUN wget -O - https://apt.kitware.com/keys/kitware-archive-latest.asc 2>/dev/null | gpg --dearmor - | tee /etc/apt/trusted.gpg.d/kitware.gpg >/dev/null &&     echo 'deb https://apt.kitware.com/ubuntu/ noble main' | tee /etc/apt/sources.list.d/kitware.list >/dev/null &&     apt-get update &&     apt-get install -y cmake &&     rm -rf /var/lib/apt/lists/*

# Set Python 3.12 as default python.
RUN update-alternatives --install /usr/bin/python python /usr/bin/python3.12 1 &&     update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.12 1

# Create a non-root user for development.
RUN useradd -m -s /bin/bash developer &&     usermod -aG sudo developer &&     echo "developer ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

USER developer

WORKDIR /workspace
RUN git clone --branch ${EXECUTORCH_REF} https://github.com/pytorch/executorch.git &&     cd executorch &&     git submodule sync --recursive &&     git submodule update --init --recursive

RUN python -m venv /workspace/executorch-venv
ENV PATH="/workspace/executorch/examples/arm/ethos-u-scratch/arm-gnu-toolchain-13.3.rel1-arm-none-eabi/bin:/workspace/executorch-venv/bin:$PATH"

# Seed the 1.2-compatible Torch stack before the source install. ExecuTorch's
# --use-pt-pinned-commit path expects torch to already exist in CI-like setups.
RUN pip install --no-cache-dir --upgrade pip setuptools wheel &&     pip install --no-cache-dir --extra-index-url ${TORCH_WHL_INDEX}         torch==2.11.0         "torchvision>=0.26.0"         "torchaudio>=2.11.0"

# Install ExecuTorch from the checked out release/1.2 source tree so the image
# stays aligned with upstream branch-specific Python and submodule dependencies.
WORKDIR /workspace/executorch
RUN ./install_executorch.sh --use-pt-pinned-commit

# CRITICAL: remove -fPIC from the checked out source tree after the host-side
# Python install succeeds. Zephyr bare-metal links with -fno-pic and later ARM
# library builds from this tree must not reintroduce _GLOBAL_OFFSET_TABLE_.
RUN python - <<'PY_PATCH'
from pathlib import Path
path = Path('/workspace/executorch/CMakeLists.txt')
text = path.read_text()
original = text
text = text.replace('$<$<NOT:$<CXX_COMPILER_ID:MSVC>>:-fPIC>', '')
text = text.replace('-fPIC>', '>')
text = text.replace(' -fPIC\\n', '\\n')
text = text.replace(' -fPIC ', ' ')
if text == original:
    raise SystemExit('Did not find any -fPIC entries to patch in /workspace/executorch/CMakeLists.txt')
path.write_text(text)
print(f'Removed {original.count("-fPIC")} -fPIC occurrences from {path}')
PY_PATCH

# Setup ARM environment using the upstream Arm helper script. This pulls in the
# release/1.2 Arm-side requirements (including Vela/TOSA support) from the
# checked out ExecuTorch tree.
RUN ./examples/arm/setup.sh --i-agree-to-the-contained-eula

# Rename architecture-specific toolchain folder to a stable neutral name for
# multi-arch host support.
RUN if [ -d "examples/arm/ethos-u-scratch" ]; then         cd examples/arm/ethos-u-scratch &&         TOOLCHAIN_DIR=$(ls -d arm-gnu-toolchain-13.3.rel1-*-arm-none-eabi 2>/dev/null | head -1) &&         if [ -n "$TOOLCHAIN_DIR" ] && [ "$TOOLCHAIN_DIR" != "arm-gnu-toolchain-13.3.rel1-arm-none-eabi" ]; then             echo "Renaming $TOOLCHAIN_DIR to arm-gnu-toolchain-13.3.rel1-arm-none-eabi" &&             mv "$TOOLCHAIN_DIR" arm-gnu-toolchain-13.3.rel1-arm-none-eabi;         else             echo "Toolchain already has neutral name or not found";         fi;     else         echo "Toolchain scratch directory not found; skipping rename";     fi

RUN if [ -f "examples/arm/ethos-u-setup/arm-none-eabi-gcc.cmake" ]; then         echo "ARM setup successful - toolchain file found";     else         echo "ARM setup failed - toolchain file missing";         exit 1;     fi

# Verify tool installation.
RUN python -c "import executorch; print('ExecuTorch installed successfully')" &&     python -c "import torch; print(f'PyTorch {torch.__version__} installed')" &&     python -c "import torchvision, torchaudio; print(f'torchvision {torchvision.__version__}, torchaudio {torchaudio.__version__}')" &&     python -c "from ethosu.vela import vela; print('Ethos-U Vela installed')" &&     arm-none-eabi-gcc --version | head -1 &&     cmake --version | head -1

CMD ["bash"]
