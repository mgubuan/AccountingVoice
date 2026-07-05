"""Lightweight realtime/accounting demo server.

This entrypoint intentionally starts only the OpenAI Realtime-compatible HTTP
surface backed by a single lightweight PipelineUnit. It avoids the heavyweight
STT/VAD/TTS stack so operators can quickly prove that:

1. the realtime server binds a port,
2. `/v1/pool` responds, and
3. `/v1/usage` responds.

The repo-native founder-demo scripts use this module as their launch target.
"""

from __future__ import annotations

import argparse
from queue import Queue
from threading import Event as ThreadingEvent

import uvicorn

from speech_to_speech.api.openai_realtime.pipeline_unit import PipelineUnit
from speech_to_speech.api.openai_realtime.service import RealtimeService
from speech_to_speech.api.openai_realtime.websocket_router import create_app
from speech_to_speech.pipeline.cancel_scope import CancelScope


def build_demo_app():
    text_prompt_queue = Queue()
    should_listen = ThreadingEvent()
    should_listen.set()
    service = RealtimeService(
        text_prompt_queue=text_prompt_queue,
        should_listen=should_listen,
    )
    unit = PipelineUnit(
        index=0,
        service=service,
        cancel_scope=CancelScope(),
        should_listen=should_listen,
        response_playing=ThreadingEvent(),
        input_queue=Queue(),
        output_queue=Queue(),
        text_output_queue=Queue(),
        text_prompt_queue=text_prompt_queue,
        handlers=[],
    )
    return create_app(pool=[unit], stop_event=ThreadingEvent())


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Start the lightweight realtime/accounting founder-demo server."
    )
    parser.add_argument("--host", default="127.0.0.1", help="Bind host. Default: 127.0.0.1")
    parser.add_argument("--port", type=int, default=8765, help="Bind port. Default: 8765")
    parser.add_argument("--log-level", default="info", help="Uvicorn log level. Default: info")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    uvicorn.run(
        build_demo_app(),
        host=args.host,
        port=args.port,
        log_level=args.log_level,
    )


if __name__ == "__main__":
    main()
