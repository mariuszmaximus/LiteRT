# CLANG64 OpenCL GPU experiment — 2026-12-11

GPU execution succeeded on NVIDIA Quadro P400 (2 GiB, driver 537.42), with
Intel Core i9-9900K as the CPU. This uses the legacy TFLite GPU delegate and
OpenCL, not the new LiteRT CompiledModel/WebGPU API.

## Runtime change

`TFLITE_ENABLE_GPU=ON` compiled the delegate into `libtensorflow-lite.a`, but
the C API DLL did not initially export its entry points. `gpu_delegate.def`
roots and exports Create/Delete/OptionsDefault on Windows. The MinGW link
also retains automatic exports for the existing C API. GPU headers and the
XNNPACK delegate header are installed for consumers.

Build and stage separately from the installed CPU-only pacman package:

```powershell
cmake -S tflite/c -B build-clang64 -DTFLITE_ENABLE_GPU=ON
cmake --build build-clang64 --target tensorflowlite_c --parallel 4
cmake --install build-clang64 --prefix "$PWD/_out/gpu-test"
```

The demo's GPU build links this staged import library. Runtime module
inspection confirmed it loaded `_out/gpu-test/bin/libtensorflowlite_c.dll`.
Do not use the older CPU-only DLL from the pacman package for this experiment.
The updated PKGBUILD now builds a pinned GPU-enabled snapshot. Upgrade the
installed package explicitly after rebuilding it; the previous CPU-only
package is not changed by a local runtime build.

## Method

- Demo: `imx8_demo/main_npu.cpp`, Release CLANG64.
- Model: `plod_1x1_512x256_hw_1ch/best_int8.tflite`.
- Image: `sample_frame.png`, rotated with `--hw-rotated-left`.
- Same executable, DLL, image preprocessing and model for all modes.
- GPU: OpenCL only, sustained-speed preference, maximum-precision priority,
  quantized-model support enabled, default maximum of one delegated partition.
- XNNPACK: explicitly attached CPU delegate, four threads.
- Plain CPU: four interpreter threads, no explicitly attached delegate. The
  runtime's CreateOpResolver uses BuiltinOpResolverWithoutDefaultDelegates.
- One untimed warm-up, followed by 32 measured Invoke calls in the initial
  comparison. Repeated GPU/XNNPACK comparison uses 64 calls per run and changes
  backend order (GPU/XNNPACK, XNNPACK/GPU, GPU/XNNPACK).
- Initialization, preprocessing, drawing and image saving are excluded.
- Desktop remained active. GPU memory use before repeated runs was about
  1764–1784 MiB; this is whole-device usage, not model allocation.

## Measurements

Initial comparison:

| Backend | Mean ms | Median ms | p95 ms | Runs |
|---|---:|---:|---:|---:|
| Plain CPU | 471.82 | 455.89 | 552.67 | 32 |
| CPU + XNNPACK | 17.11 | 17.06 | 17.99 | 32 |
| GPU OpenCL | 53.33 | 48.36 | 75.16 | 32 |

Repeated comparison:

| Round | GPU mean / median / p95 ms | XNNPACK mean / median / p95 ms |
|---|---|---|
| 1 | 13.39 / 13.34 / 13.90 | 17.70 / 17.24 / 19.95 |
| 2 | 15.05 / 14.64 / 17.43 | 17.89 / 17.47 / 20.74 |
| 3 | 14.84 / 13.61 / 19.73 | 17.23 / 17.11 / 18.67 |

The equal-weight mean of the repeated runs is 14.43 ms GPU vs 17.61 ms XNNPACK:
approximately 18% less inference time, or 1.22x throughput, on GPU. The earlier
53.33 ms GPU result must not be discarded: performance is variable on this
active desktop, and the measurements do not identify its cause conclusively.

GPU logs reported `Initialized OpenCL-based API` and `Created 1 GPU delegate
kernels`. This confirms actual delegation, not full-graph GPU coverage.

## Output comparison

At confidence threshold 0.25:

| Backend | Boxes (xyxy) | Confidence |
|---|---|---|
| Plain CPU | [252,150,386,254]; [345,1,473,106] | 0.3274; 0.2513 |
| XNNPACK | [251,150,385,254] | 0.3526 |
| GPU | [251,150,386,254]; [345,1,474,106] | 0.4054; 0.2571 |

Outputs are not identical. The second plain-CPU/GPU detection is close to the
threshold, but the XNNPACK score for that candidate was not recorded. No claim
of equivalent accuracy is made; validate on a representative dataset before
choosing a production backend.

Full local logs and output images are in the demo's `build/gpu-test/` directory.
