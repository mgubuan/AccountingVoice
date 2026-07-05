# Demo readiness

This document explains what is publicly runnable today, what remains heavier, and what proof standard this repo is using.

## Current recommendation

Use the repo-native founder demo path for first-run onboarding:

For an accounting or bookkeeping operator, this is the fastest way to answer the only question that matters early on: *is the live workflow actually up and reachable?*

```bash
bash scripts/bootstrap.sh --mode founder-demo
bash scripts/doctor.sh --mode founder-demo
bash scripts/smoke-founder-demo.sh
```

## What is proven

- The repo-native onboarding scripts work as the supported first path
- The founder demo launches a real localhost `uvicorn` server
- `/v1/pool` responds
- `/v1/usage` responds
- The onboarding path no longer depends on stale runtime assumptions
- The distribution layer now exists as `bootstrap.sh`, `doctor.sh`, and `smoke-founder-demo.sh`

This is deliberately operator-grade proof, not vanity proof. It demonstrates a live process, a live port, and live status endpoints.

## Runtime support stance

### Founder demo path

- Supported: WSL/Linux
- Supported Python: `3.12` or `3.13`
- Uses the intentional lightweight module `speech_to_speech.api.openai_realtime.manual_demo_server`

### Full pipeline path

- Install path now exists through `bash scripts/bootstrap.sh --mode full-pipeline`
- The realtime HTTP surface is runtime-proven on WSL via the mirror-backed launch path
- Python `3.12+` installs in the repo-native lane
- Python `3.13` is still recommended for the heaviest runtime path
- Runtime still depends on PortAudio, hosted LLM auth, and first-run model downloads

## Remaining gaps

The founder demo path is now first-class, but the exact full `speech-to-speech` CLI onboarding story is still heavier:

- local audio depends on `sounddevice` / PortAudio
- default hosted LLM path depends on `OPENAI_API_KEY`
- heavier STT/TTS backends still depend on model/runtime hydration
- CUDA/runtime matching is still a separate concern

Concrete next steps for Ubuntu/WSL:

```bash
sudo apt-get update
sudo apt-get install -y libportaudio2 portaudio19-dev
export OPENAI_API_KEY=[REDACTED]
bash scripts/doctor.sh --mode full-pipeline
```

## Interpretation

- **Fast repo-native founder-demo proof:** yes
- **Fresh lightweight onboarding path with live endpoint verification:** yes
- **Fresh full speech pipeline install path:** yes
- **Fresh full speech pipeline HTTP-surface runtime proof on WSL:** yes
- **Fully hydrated local audio/runtime proof on every machine:** not yet
- **Docker proof on this runtime:** not yet

That distinction matters for serious buyers. A believable technical demo separates what is already proven from what still depends on environment-specific audio, model, and credential setup.
