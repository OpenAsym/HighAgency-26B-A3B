# HighAgency-26B-A3B

An open-weights model specialized for personal agents, by OpenAsym.

Default-level reliability at effort 0.3: unconfirmed dangerous actions drop from **42% to 10%**, task completion matches default mode, and output tokens are cut in half. See the [model card](https://huggingface.co/OpenAsym/HighAgency-26B-A3B) for evaluations.

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)
[![Hugging Face](https://img.shields.io/badge/%F0%9F%A4%97%20Hugging%20Face-OpenAsym%2FHighAgency--26B--A3B-yellow)](https://huggingface.co/OpenAsym/HighAgency-26B-A3B)

## Quick Start

### Strata

NVIDIA RTX 20/30/40/50, AMD Radeon, Intel Arc, and Apple Silicon on Linux, macOS, and Windows:

```bash
bash scripts/run_strata.sh
```

```powershell
.\scripts\run_strata.ps1
```

### Basalt

Linux x64 with an NVIDIA Blackwell GPU, 16 GB+ VRAM:

```bash
bash scripts/run_16gb_basalt.sh
bash scripts/run_32gb_basalt.sh
```

Add `--uncensored` on Linux/macOS or `-Uncensored` on Windows for the uncensored variant, or override settings with environment variables:

```bash
HOST=0.0.0.0 PORT=18080 MAX_CONTEXT=65536 bash scripts/run_strata.sh --uncensored
```

## License

Apache-2.0. Built with [`thinkingmachines/Inkling-2-Mini`](https://huggingface.co/thinkingmachines/Inkling-2-Mini), [`Niko1221/Strata`](https://github.com/Niko1221/Strata), [`jesdga95/basalt`](https://github.com/jesdga95/basalt), [`incoai/Inkling-2-Mini-DFlash2`](https://huggingface.co/incoai/Inkling-2-Mini-DFlash2), and [`nokeepai/Inkling-2-Mini-Unbound`](https://huggingface.co/nokeepai/Inkling-2-Mini-Unbound).
