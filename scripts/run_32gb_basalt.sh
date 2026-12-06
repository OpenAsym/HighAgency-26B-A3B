#!/usr/bin/env bash
set -euo pipefail

HF_REPO="${HF_REPO:-OpenAsym/HighAgency-26B-A3B}"
BASALT_VER="${BASALT_VER:-v0.6.0}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.highagency}"
HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8080}"
MAX_CONTEXT="${MAX_CONTEXT:-131072}"
KV_CACHE="${KV_CACHE:-fp8}"
PARALLEL="${PARALLEL:-2}"

UNCENSORED=0
for arg in "$@"; do
  case "$arg" in
    --uncensored) UNCENSORED=1 ;;
    -h|--help)
      echo "Usage: bash scripts/run_32gb_basalt.sh [--uncensored]"
      exit 0
      ;;
    *) echo "Unknown flag: $arg" >&2; exit 1 ;;
  esac
done

if [ "$UNCENSORED" -eq 1 ]; then
  PACK_NAME="HighAgency-26B-A3B-Uncensored-NVFP4-MX8-DFlash2.basalt"
  ALIAS="HighAgency-26B-A3B-Uncensored"
else
  PACK_NAME="HighAgency-26B-A3B-NVFP4-MX8-DFlash2.basalt"
  ALIAS="HighAgency-26B-A3B"
fi

mkdir -p "$INSTALL_DIR/basalt" "$INSTALL_DIR/models"
PACK_PATH="$INSTALL_DIR/models/$PACK_NAME"

find_basalt_bin() {
  if [ -x "$INSTALL_DIR/basalt/bin/basalt" ]; then
    echo "$INSTALL_DIR/basalt/bin/basalt"
  elif [ -x "$INSTALL_DIR/basalt/basalt" ]; then
    echo "$INSTALL_DIR/basalt/basalt"
  else
    return 1
  fi
}

if ! BASALT_BIN="$(find_basalt_bin)"; then
  echo "Downloading Basalt $BASALT_VER..."
  TARBALL="$INSTALL_DIR/basalt-$BASALT_VER.tar.gz"
  curl -fL "https://github.com/jesdga95/basalt/releases/download/${BASALT_VER}/basalt-${BASALT_VER}-linux-x64.tar.gz" -o "$TARBALL"
  tar -xzf "$TARBALL" -C "$INSTALL_DIR/basalt" --strip-components=1 2>/dev/null || tar -xzf "$TARBALL" -C "$INSTALL_DIR/basalt"
  rm -f "$TARBALL"
  BASALT_BIN="$(find_basalt_bin || true)"
  if [ -z "$BASALT_BIN" ]; then
    echo "Error: basalt binary not found under $INSTALL_DIR/basalt" >&2
    exit 1
  fi
  chmod +x "$BASALT_BIN"
fi

if [ ! -f "$PACK_PATH" ]; then
  echo "Downloading $PACK_NAME..."
  URL="https://huggingface.co/${HF_REPO}/resolve/main/basalt/${PACK_NAME}"
  if command -v hf >/dev/null 2>&1; then
    hf download "$HF_REPO" "basalt/$PACK_NAME" --local-dir "$INSTALL_DIR/models_dl"
    mv "$INSTALL_DIR/models_dl/basalt/$PACK_NAME" "$PACK_PATH"
    rm -rf "$INSTALL_DIR/models_dl"
  elif command -v huggingface-cli >/dev/null 2>&1; then
    huggingface-cli download "$HF_REPO" "basalt/$PACK_NAME" --local-dir "$INSTALL_DIR/models_dl"
    mv "$INSTALL_DIR/models_dl/basalt/$PACK_NAME" "$PACK_PATH"
    rm -rf "$INSTALL_DIR/models_dl"
  else
    curl -fL -C - "$URL" -o "${PACK_PATH}.part"
    mv "${PACK_PATH}.part" "$PACK_PATH"
  fi
fi

echo "Serving $ALIAS on http://${HOST}:${PORT}/v1"

exec "$BASALT_BIN" serve "$PACK_PATH" \
  --alias "$ALIAS" \
  --host "$HOST" --port "$PORT" \
  --max-context "$MAX_CONTEXT" \
  --kv "$KV_CACHE" \
  --parallel "$PARALLEL" \
  --temperature 1.0 --top-p 1.0
