#!/usr/bin/env bash
set -euo pipefail

# Downloads and verifies the official ggml-org/llama.cpp prebuilt Apple XCFramework.
# Release b13844 includes Metal-accelerated dynamic frameworks for:
#   - ios-arm64 (physical iOS devices)
#   - macos-arm64_x86_64 (macOS CI inference verification)

LLAMA_TAG="${LLAMA_TAG:-b13844}"
URL="https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_TAG}/llama-${LLAMA_TAG}-xcframework.zip"
DEST_DIR="Vendor"
XCFRAMEWORK_PATH="${DEST_DIR}/llama.xcframework"
ZIP_PATH="/tmp/llama-${LLAMA_TAG}-xcframework.zip"

if [ -d "${XCFRAMEWORK_PATH}/ios-arm64/llama.framework" ] && [ -d "${XCFRAMEWORK_PATH}/macos-arm64_x86_64/llama.framework" ]; then
  echo "llama.xcframework (${LLAMA_TAG}) already present at ${XCFRAMEWORK_PATH}"
  exit 0
fi

mkdir -p "${DEST_DIR}"
echo "Downloading official llama.cpp XCFramework (${LLAMA_TAG}) from ${URL}..."
curl -fL --retry 3 --retry-delay 5 "${URL}" -o "${ZIP_PATH}"

echo "SHA-256 of downloaded archive:"
shasum -a 256 "${ZIP_PATH}"

rm -rf "${XCFRAMEWORK_PATH}" /tmp/llama-xcf-extract
mkdir -p /tmp/llama-xcf-extract
unzip -q "${ZIP_PATH}" -d /tmp/llama-xcf-extract

FOUND_XCF=$(find /tmp/llama-xcf-extract -maxdepth 3 -name "llama.xcframework" -type d | head -n 1)
if [ -z "${FOUND_XCF}" ]; then
  echo "ERROR: llama.xcframework not found inside archive"
  exit 1
fi

mv "${FOUND_XCF}" "${XCFRAMEWORK_PATH}"
rm -rf /tmp/llama-xcf-extract "${ZIP_PATH}"

echo "Installed llama.xcframework slices:"
ls -la "${XCFRAMEWORK_PATH}"
file "${XCFRAMEWORK_PATH}/ios-arm64/llama.framework/llama" || true
