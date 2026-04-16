# Corstone-320 YOLO26n Flow (ExecuTorch + Zephyr)

This README documents the additional Corstone-320 + YOLO26n steps added on
top of the base project. It assumes the base prerequisites and tooling are
already installed.

## Overview

- Target: `mps4/corstone320/fvp` (AVH-SSE-320)
- Backend: Ethos-U85 (256 MAC)
- Model: YOLO26n (640x640)
- Input: Embedded image, resized to 640x640, scaled to [0, 1]
- Large buffers: DDR-backed RAM

## Model

Place your PTE model here, or pass it via `MODEL_PTE`:

This branch intentionally excludes `.pte` binaries from git.

```
/Users/mardom02/git_src/CMSIS-Zephyr-Executorch/executorch-yolo26n/model/yolo26n_ethosu_u85_512_640.pte
```

## Build and Run

### Step 1: Build the ExecuTorch 1.2 Docker Image

```bash
docker build -f executorch-yolo26n/zephyr/.docker/Dockerfile -t executorch-arm-builder .
```

### Step 2: Generate AI Layer (Model + Input)

This step generates the embedded input header and builds ExecuTorch libs.

```bash
docker run --rm \
  -e MODEL_PTE=/workspace2/model/yolo26n_ethosu_u85_512_640.pte \
  -e MODEL_IMGSZ=640 \
  -v $(pwd)/executorch-yolo26n:/workspace2 \
  executorch-arm-builder:latest \
  /workspace2/zephyr/scripts/local_workflow.sh
```

### Step 3: Build the Zephyr Application (CMSIS)

```bash
cbuild zephyr.csolution.yml --context executorch-yolo26n.Debug+AVH-SSE-320 -r
```

### Step 4: Run on FVP

```bash
FVP_Corstone_SSE-320 \
  -a /Users/mardom02/git_src/CMSIS-Zephyr-Executorch/out/executorch-yolo26n/AVH-SSE-320/Debug/zephyr/zephyr.elf \
  -C mps4_board.subsystem.iotss3_systemcontrol.INITSVTOR_RST=0 \
  -C mps4_board.subsystem.cpu0.MPU_S=16 \
  -C mps4_board.uart0.out_file=- \
  -C mps4_board.uart0.unbuffered_output=1 \
  -C mps4_board.uart1.out_file=- \
  -C mps4_board.uart1.unbuffered_output=1 \
  -C mps4_board.visualisation.disable-visualisation=1 \
  -C vis_hdlcd.disable_visualisation=1 \
  -C mps4_board.telnetterminal0.start_telnet=0 \
  -C mps4_board.telnetterminal1.start_telnet=0 \
  -C mps4_board.telnetterminal2.start_telnet=0
```

## Notes

- RAM is moved to DDR for large model buffers via `mps4_corstone320_fvp.conf`.
- The model blob (`network_model_sec`) is placed in flash (ROMABLE_REGION).
- The sample prints decoded detections without NMS.
