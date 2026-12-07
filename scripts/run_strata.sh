#!/usr/bin/env bash
set -euo pipefail

HF_REPO="${HF_REPO:-OpenAsym/HighAgency-26B-A3B}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.highagency}"
HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8080}"
MAX_CONTEXT="${MAX_CONTEXT:-}"
KV_CACHE="${KV_CACHE:-}"
PARALLEL="${PARALLEL:-}"
DRAFTING="${DRAFTING:-}"
API_KEY="${API_KEY:-}"
DFLASH2_URL="${DFLASH2_URL:-https://huggingface.co/strata-engine/Inkling-2-Mini-DFlash2/resolve/04ecd36faef74e696f0a7b6b3c119264442a6234/Inkling-2-Mini-DFlash2-mix.safetensors}"

UNCENSORED=0
for arg in "$@"; do
  case "$arg" in
    --uncensored) UNCENSORED=1 ;;
    -h|--help)
      echo "Usage: bash scripts/run_strata.sh [--uncensored]"
      exit 0
      ;;
    *) echo "Unknown flag: $arg" >&2; exit 1 ;;
  esac
done

if [ "$UNCENSORED" -eq 1 ]; then
  PACK_NAME="HighAgency-26B-A3B-Uncensored-SQv2-20.strata"
  ALIAS="HighAgency-26B-A3B-Uncensored"
else
  PACK_NAME="HighAgency-26B-A3B-SQv2-20.strata"
  ALIAS="HighAgency-26B-A3B"
fi

MODEL_DIR="$INSTALL_DIR/models/strata"
mkdir -p "$MODEL_DIR"
PACK_PATH="$MODEL_DIR/$PACK_NAME"
DFLASH2_PATH="$MODEL_DIR/dflash2.safetensors"

find_strata_bin() {
  if command -v strata >/dev/null 2>&1; then
    command -v strata
  elif [ -x "$HOME/.local/bin/strata" ]; then
    echo "$HOME/.local/bin/strata"
  else
    return 1
  fi
}

if ! STRATA_BIN="$(find_strata_bin)"; then
  echo "Installing Strata..."
  INSTALLER="$INSTALL_DIR/install_strata.sh"
  curl -fsSL --connect-timeout 15 --max-time 120 \
    "https://github.com/Niko1221/Strata/releases/latest/download/install.sh" \
    -o "$INSTALLER"
  sh "$INSTALLER"
  rm -f "$INSTALLER"
  STRATA_BIN="$(find_strata_bin || true)"
  if [ -z "$STRATA_BIN" ]; then
    echo "Error: strata binary not found after install" >&2
    exit 1
  fi
fi

if [ ! -f "$PACK_PATH" ]; then
  echo "Downloading $PACK_NAME..."
  URL="https://huggingface.co/${HF_REPO}/resolve/main/strata/${PACK_NAME}"
  if command -v hf >/dev/null 2>&1; then
    hf download "$HF_REPO" "strata/$PACK_NAME" --local-dir "$INSTALL_DIR/models_dl"
    mv "$INSTALL_DIR/models_dl/strata/$PACK_NAME" "$PACK_PATH"
    rm -rf "$INSTALL_DIR/models_dl"
  elif command -v huggingface-cli >/dev/null 2>&1; then
    huggingface-cli download "$HF_REPO" "strata/$PACK_NAME" --local-dir "$INSTALL_DIR/models_dl"
    mv "$INSTALL_DIR/models_dl/strata/$PACK_NAME" "$PACK_PATH"
    rm -rf "$INSTALL_DIR/models_dl"
  else
    curl -fL -C - "$URL" -o "${PACK_PATH}.part"
    mv "${PACK_PATH}.part" "$PACK_PATH"
  fi
fi

if [ ! -f "$DFLASH2_PATH" ]; then
  echo "Downloading DFlash 2 drafter..."
  curl -fL -C - "$DFLASH2_URL" -o "${DFLASH2_PATH}.part"
  mv "${DFLASH2_PATH}.part" "$DFLASH2_PATH"
fi

ARGS=(
  launch
  --model-path "$PACK_PATH"
  --custom-label "$ALIAS"
  --vision off
  --port "$PORT"
  --restart
  --yes
  --no-tui
)

if [ "$HOST" = "127.0.0.1" ] || [ "$HOST" = "localhost" ]; then
  ARGS+=(--access local)
elif [ "$HOST" = "0.0.0.0" ]; then
  ARGS+=(--access lan)
else
  ARGS+=(--listen "$HOST")
fi

if [ -n "$MAX_CONTEXT" ]; then ARGS+=(--context "$MAX_CONTEXT"); fi
if [ -n "$KV_CACHE" ]; then ARGS+=(--kv "$KV_CACHE"); fi
if [ -n "$PARALLEL" ]; then ARGS+=(--parallel "$PARALLEL"); fi
if [ -n "$DRAFTING" ]; then ARGS+=(--drafting "$DRAFTING"); fi
if [ -n "$API_KEY" ]; then ARGS+=(--api-key "$API_KEY"); fi

exec "$STRATA_BIN" "${ARGS[@]}"
