#!/usr/bin/env bash
set -euo pipefail

# Downloads the verified Qwen3.5-2B-Q4_K_M.gguf starter model for embedding into HIGH-BUDDY-v2.0.0.ipa.
# Why Qwen3.5-2B-Q4_K_M (~1.38 GB) instead of Qwen3.5-4B-Q4_K_M (3.03 GB) inside the IPA:
#   GitHub Releases enforces a hard 2 GiB (2,147,483,648 bytes) per-asset limit.
#   Bundling Qwen3.5-2B-Q4_K_M keeps HIGH-BUDDY-v2.0.0.ipa under 2 GiB so users get real offline
#   Qwen3.5 inference immediately upon install, while Qwen3.5-4B-Q4_K_M is one-tap downloadable
#   inside the in-app Model Library.

MODEL_NAME="${1:-Qwen3.5-2B-Q4_K_M.gguf}"
MODEL_URL="${2:-https://huggingface.co/unsloth/Qwen3.5-2B-GGUF/resolve/main/Qwen3.5-2B-Q4_K_M.gguf}"
DEST_DIR="BundledModels"
DEST_FILE="${DEST_DIR}/${MODEL_NAME}"

mkdir -p "${DEST_DIR}"

if [ -f "${DEST_FILE}" ] && [ "$(wc -c < "${DEST_FILE}")" -gt 100000000 ]; then
  echo "Model already present: ${DEST_FILE}"
else
  echo "Downloading ${MODEL_NAME} from ${MODEL_URL}..."
  curl -fL --retry 3 --retry-delay 5 "${MODEL_URL}" -o "${DEST_FILE}.part"
  mv "${DEST_FILE}.part" "${DEST_FILE}"
fi

# Verify GGUF magic header ("GGUF" = 47 47 55 46)
MAGIC=$(head -c 4 "${DEST_FILE}")
if [ "${MAGIC}" != "GGUF" ]; then
  echo "ERROR: Downloaded file does not have a valid GGUF magic header (got '${MAGIC}')"
  rm -f "${DEST_FILE}"
  exit 1
fi

SIZE_BYTES=$(wc -c < "${DEST_FILE}" | tr -d ' ')
SHA256=$(shasum -a 256 "${DEST_FILE}" | awk '{print $1}')
echo "Verified GGUF model: ${DEST_FILE}"
echo "  Size:   ${SIZE_BYTES} bytes"
echo "  SHA256: ${SHA256}"
