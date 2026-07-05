# Founder demo runbook

## Goal

Give a new operator the shortest credible repo-native path to a working realtime/accounting proof.

This runbook is intentionally about the lightweight founder demo slice, not the full heavyweight speech stack.

If you are evaluating the repo for the first time, start here before attempting the heavier full-pipeline lane.

## Canonical path

Run these commands from the repo root:

```bash
bash scripts/bootstrap.sh --mode founder-demo
bash scripts/doctor.sh --mode founder-demo
bash scripts/smoke-founder-demo.sh
```

## What the scripts do

`bootstrap.sh --mode founder-demo`
- the canonical bootstrap command
- delegates to the founder-demo environment setup path

`doctor.sh --mode founder-demo`
- inspects repo path, Python, founder-demo env, imports, and current process/port state

`smoke-founder-demo.sh`
- runs bootstrap
- launches the founder-demo service
- verifies process, port, `/v1/pool`, and `/v1/usage`

`setup-founder-demo.sh`
- requires Python `3.12` or `3.13`
- creates a clean demo env under `~/.cache/accounting-voice-fork-founder-demo/venv`
- installs only the packages needed for the realtime/accounting proof
- mirrors `src/` into `~/.cache/accounting-voice-fork-founder-demo/repo/src`

`run-founder-demo.sh`
- syncs the source mirror
- launches `speech_to_speech.api.openai_realtime.manual_demo_server`
- writes PID and logs under `~/.cache/accounting-voice-fork-founder-demo/state`

`check-founder-demo.sh`
- verifies the process is alive
- verifies the port is open
- verifies `/v1/pool` returns `200`
- verifies `/v1/usage` returns `200`
- reports which heavier optional runtime modules are still missing

## Why this path exists

The exact historical repo-local venv path was tied to `/workspace/accounting-voice-fork` and a Python `3.13` runtime. In the original WSL recovery work, the live checkout path was machine-specific and not safe to treat as portable public documentation.

That created two real onboarding problems:

1. stale absolute-path assumptions in the old venv wrappers
2. Python ABI mismatch between prebuilt `3.13` wheels and a live WSL `3.12` interpreter

The founder-demo scripts remove that session lore and make the demo reproducible from the real checkout path.

## Supported runtime

For this founder-demo path:

- WSL or Linux
- Python `3.12` or `3.13`

For the full pipeline path:

- Python `3.13` is currently the safest repo choice
- heavier local model/audio dependencies still need separate hydration

## Success criteria

The founder demo is considered up only when all of these are true:

1. the process is alive
2. the port is open
3. `GET /v1/pool` returns `200`
4. `GET /v1/usage` returns `200`

## What this proves

- the realtime server path binds and serves
- the accounting-aware pool/usage endpoints respond
- a new operator can get to a working proof quickly from the repo itself

## What this does not prove

- the full VAD/STT/TTS runtime is hydrated
- the full `speech-to-speech` CLI path is ready on every machine
- Docker deployment is validated in this runtime
- local audio prerequisites like PortAudio are satisfied
- hosted-provider credentials like `OPENAI_API_KEY` are present

## Separate full-pipeline lane

The repo now has a separate heavier install lane:

```bash
bash scripts/bootstrap.sh --mode full-pipeline
bash scripts/doctor.sh --mode full-pipeline
```

That lane installs the full package and checks CLI/import health, but it is intentionally separate from the founder-demo proof because runtime concerns like PortAudio, `OPENAI_API_KEY`, and model downloads still apply.

For the current public support stance across both lanes, see [`docs/demo-readiness.md`](./demo-readiness.md).
