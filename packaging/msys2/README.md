# Experimental MSYS2 CLANG64 package

This recipe builds the TensorFlow Lite-compatible **C API**, not the complete
LiteRT SDK or the C++ development libraries. It uses commit
`6480a96e98eccf28ce386b624839a756b93eb636` of the `mariuszmaximus/LiteRT`
fork, including the MinGW fixes, C API installation rules and GPU exports.
Both `TFLITE_ENABLE_GPU` and `TFLITE_ENABLE_XNNPACK` are ON. The package
version is a local snapshot identifier, not an upstream release version.

Initial validation: Bash syntax and `makepkg --printsrcinfo` passed, the
downloaded archive matches the recorded SHA-256, and `check()` / `package()`
were exercised using the existing CLANG64 build. A C program also compiled,
linked and ran using only the staged headers/import library and DLL (plus
MSYS2 runtime dependencies).

The previous CPU-only `makepkg-mingw` build and `pacman -U` installation completed
successfully. `imx8_demo` was then configured in a separate build directory
against `C:/msys64/clang64`, compiled and run with the installed package. The
`plod_1x1_512x256_hw_1ch` model on the rotated `sample_frame.png` produced two
detections, matching the earlier local-DLL result. This validates this local
installation; an isolated clean-environment build remains to be tested.

The new GPU-enabled runtime was built locally and tested with actual OpenCL
inference on a Quadro P400; see [GPU_EXPERIMENT.md](GPU_EXPERIMENT.md). The
updated recipe's checks are tested against that build. A full package rebuild
from this new snapshot is still required; the earlier pacman installation is
not automatically upgraded by editing this recipe.

## Build

Open an **MSYS2 CLANG64** terminal and run from this directory:

```bash
pacman -S --needed base-devel git mingw-w64-clang-x86_64-toolchain \
  mingw-w64-clang-x86_64-cmake mingw-w64-clang-x86_64-ninja \
  mingw-w64-clang-x86_64-python
MINGW_ARCH=clang64 makepkg-mingw -sCLf
```

The recipe checks the source archive SHA-256, builds in `src/build-CLANG64`,
then compiles and runs a small C API test. The test verifies DLL loading,
version reporting and interpreter-options allocation. A second C++ test checks
GPU and XNNPACK delegate exports and creation/deletion. GPU initialization is
lazy, so this test does not require a usable GPU or prove GPU inference.
The default build parallelism is four; override it with
`CMAKE_BUILD_PARALLEL_LEVEL=6` if desired.

The result is `mingw-w64-clang-x86_64-litert-c-*.pkg.tar.zst`.
Building does not install it. Inspect and install the specific resulting file:

```bash
pacman -Qip ./mingw-w64-clang-x86_64-litert-c-0.r20261211.1.g6480a96e9-1-any.pkg.tar.zst
pacman -U ./mingw-w64-clang-x86_64-litert-c-0.r20261211.1.g6480a96e9-1-any.pkg.tar.zst
```

It installs the DLL in `/clang64/bin`, the import library and pkg-config file
in `/clang64/lib`, public headers in `/clang64/include/tflite`, and license
notices in `/clang64/share/licenses/litert-c`. GPU and XNNPACK delegate headers
are included. Runtime DLL dependencies are
provided by pacman packages, not copied into this package.

Consumer example (with `pkgconf` installed):

```bash
clang example.c $(pkg-config --cflags --libs tensorflowlite_c) -o example.exe
```

GPU execution additionally needs an OpenCL implementation from the graphics
vendor's driver (`OpenCL.dll`); this package does not install graphics drivers.
Attaching a delegate is an application decision: building support does not
automatically enable it for every interpreter.

For `imx8_demo`, configure with `-DTFLITE_ROOT=/clang64`,
`-DENABLE_TFLITE_GPU=ON` and `-DENABLE_TFLITE_XNNPACK=ON`. Run the TFLite
executable with `--gpu` for OpenCL or `--xnnpack` for optimized CPU execution.
The `--cpu` mode retains the plain CPU baseline.

The `-C` in the build command removes the old makepkg source/build staging
directories. Use it when switching to this source snapshot to avoid retaining
a CMake cache that refers to the previous snapshot's source directory. The
downloaded source archives are reused.

## Before proposing this to the official MSYS2 repository

This is a local packaging experiment, not an upstream-ready submission:

- CMake still downloads dependencies during `build()`. Move those downloads
  into checksummed `source` entries or use compatible MSYS2 dependencies.
- Replace the fork-specific source patches with accepted upstream fixes or
  maintain explicit package patches.
- Audit bundled dependency license notices, including notices embedded in
  source files, and adjust package license metadata accordingly.
- Repeat the package build and inference test in an isolated clean environment.
- Review supported environments and naming with the MSYS2 maintainers.

When changing `_commit`, download the new archive, update `sha256sums` and
the snapshot `pkgver`. Increment `pkgrel` for packaging-only changes.

References: [Creating Packages](https://www.msys2.org/wiki/Creating-Packages/)
and [PKGBUILD metadata](https://www.msys2.org/dev/pkgbuild/).
