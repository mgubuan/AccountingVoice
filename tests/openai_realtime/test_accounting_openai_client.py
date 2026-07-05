import asyncio
import socket
import threading
import time
from queue import Queue
from threading import Event as ThreadingEvent

import pytest
import uvicorn
from openai import AsyncOpenAI

import speech_to_speech.api.openai_realtime.websocket_router as router_module
from speech_to_speech.api.openai_realtime.pipeline_unit import PipelineUnit
from speech_to_speech.api.openai_realtime.service import RealtimeService
from speech_to_speech.api.openai_realtime.websocket_router import create_app
from speech_to_speech.pipeline.cancel_scope import CancelScope


def _free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class _ServerEnv:
    def __init__(self):
        self.text_prompt_queue: Queue = Queue()
        self.should_listen = ThreadingEvent()
        self.should_listen.set()
        self.service = RealtimeService(
            text_prompt_queue=self.text_prompt_queue,
            should_listen=self.should_listen,
        )
        self.input_queue: Queue = Queue()
        self.output_queue: Queue = Queue()
        self.text_output_queue: Queue = Queue()
        self.stop_event = ThreadingEvent()
        self.response_playing = ThreadingEvent()
        self.cancel_scope = CancelScope()
        self.unit = PipelineUnit(
            index=0,
            service=self.service,
            cancel_scope=self.cancel_scope,
            should_listen=self.should_listen,
            response_playing=self.response_playing,
            input_queue=self.input_queue,
            output_queue=self.output_queue,
            text_output_queue=self.text_output_queue,
            text_prompt_queue=self.text_prompt_queue,
            handlers=[],
        )
        self.app = create_app(pool=[self.unit], stop_event=self.stop_event)
        self.port = _free_port()
        self._server = None
        self._server_thread: threading.Thread | None = None

    def start(self):
        config = uvicorn.Config(
            self.app,
            host="127.0.0.1",
            port=self.port,
            log_level="warning",
        )
        server = uvicorn.Server(config)
        self._server = server
        self._server_thread = threading.Thread(target=server.run, daemon=True)
        self._server_thread.start()
        for _ in range(50):
            try:
                with socket.create_connection(("127.0.0.1", self.port), timeout=0.1):
                    return
            except OSError:
                time.sleep(0.1)
        raise RuntimeError("Server did not start in time")

    def stop(self):
        self.stop_event.set()
        if self._server is not None:
            self._server.should_exit = True
        if self._server_thread:
            self._server_thread.join(timeout=5)

    def make_client(self) -> AsyncOpenAI:
        return AsyncOpenAI(
            api_key="test-key",
            base_url=f"http://127.0.0.1:{self.port}/v1",
            websocket_base_url=f"ws://127.0.0.1:{self.port}/v1",
        )


@pytest.fixture
def accounting_server_env(monkeypatch):
    monkeypatch.setattr(router_module, "SESSION_END_DRAIN_TIMEOUT_S", 0.1)
    env = _ServerEnv()
    env.start()
    yield env
    env.stop()


async def _recv(conn, timeout: float = 3.0):
    return await asyncio.wait_for(conn.recv(), timeout=timeout)


@pytest.mark.asyncio
async def test_sdk_session_update_surfaces_accounting_metadata_on_pool_endpoint(accounting_server_env):
    client = accounting_server_env.make_client()

    async with client.realtime.connect(model="test") as conn:
        created = await _recv(conn)
        assert created.type == "session.created"

        await conn.send(
            {
                "type": "session.update",
                "session": {
                    "type": "realtime",
                    "metadata": {
                        "product_mode": "accounting",
                        "accounting_workflow": "cleanup-intake",
                        "require_review": True,
                        "client_id": "cli_123",
                        "client_name": "Acme Plumbing LLC",
                        "engagement_id": "eng_123",
                        "service_line": "cleanup",
                        "period_year": 2026,
                        "period_month": 6,
                    },
                },
            }
        )
        await asyncio.sleep(0.2)

        import httpx

        async with httpx.AsyncClient(base_url=f"http://127.0.0.1:{accounting_server_env.port}") as http:
            pool = await http.get("/v1/pool")
            usage = await http.get("/v1/usage")

        assert pool.status_code == 200
        assert usage.status_code == 200
        body = pool.json()
        assert body["size"] == 1
        assert body["in_use"] == 1
        assert body["units"][0]["state"] == "active"
        assert body["units"][0]["metadata"]["product_mode"] == "accounting"
        assert body["units"][0]["metadata"]["accounting_workflow"] == "cleanup-intake"
        assert body["units"][0]["metadata"]["require_review"] is True
        assert body["units"][0]["metadata"]["client_name"] == "Acme Plumbing LLC"
        assert body["units"][0]["metadata"]["period"] == "2026-06"
        assert isinstance(usage.json(), dict)
