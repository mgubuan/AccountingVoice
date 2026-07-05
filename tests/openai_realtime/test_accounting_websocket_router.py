import time
from queue import Queue
from threading import Event as ThreadingEvent

from starlette.testclient import TestClient

import speech_to_speech.api.openai_realtime.websocket_router as router_module
from speech_to_speech.api.openai_realtime.pipeline_unit import PipelineUnit
from speech_to_speech.api.openai_realtime.service import RealtimeService
from speech_to_speech.api.openai_realtime.websocket_router import create_app
from speech_to_speech.pipeline.cancel_scope import CancelScope


def _make_setup():
    text_prompt_queue: Queue = Queue()
    should_listen = ThreadingEvent()
    should_listen.set()
    service = RealtimeService(
        text_prompt_queue=text_prompt_queue,
        should_listen=should_listen,
    )
    input_queue: Queue = Queue()
    output_queue: Queue = Queue()
    text_output_queue: Queue = Queue()
    stop_event = ThreadingEvent()
    response_playing = ThreadingEvent()
    cancel_scope = CancelScope()
    unit = PipelineUnit(
        index=0,
        service=service,
        cancel_scope=cancel_scope,
        should_listen=should_listen,
        response_playing=response_playing,
        input_queue=input_queue,
        output_queue=output_queue,
        text_output_queue=text_output_queue,
        text_prompt_queue=text_prompt_queue,
        handlers=[],
    )
    app = create_app(pool=[unit], stop_event=stop_event)
    return app, service


def test_pool_endpoint_reports_accounting_session_metadata(monkeypatch):
    monkeypatch.setattr(router_module, "SESSION_END_DRAIN_TIMEOUT_S", 0.1)
    app, service = _make_setup()

    with TestClient(app) as client:
        with client.websocket_connect("/v1/realtime") as ws:
            created = ws.receive_json()
            assert created["type"] == "session.created"
            ws.send_json(
                {
                    "type": "session.update",
                    "session": {
                        "type": "realtime",
                        "metadata": {
                            "product_mode": "accounting",
                            "accounting_workflow": "cleanup-intake",
                            "require_review": "true",
                            "client_id": "cli_123",
                            "client_name": "Acme Plumbing LLC",
                            "engagement_id": "eng_123",
                            "service_line": "cleanup",
                            "period_year": "2026",
                            "period_month": "6",
                        },
                    },
                }
            )
            time.sleep(0.05)
            pool = client.get("/v1/pool")
            assert pool.status_code == 200
            body = pool.json()
            assert body["size"] == 1
            assert body["in_use"] == 1
            assert body["units"][0]["state"] == "active"
            assert body["units"][0]["session_id"] == service.connection_ids[0]
            assert body["units"][0]["metadata"]["product_mode"] == "accounting"
            assert body["units"][0]["metadata"]["accounting_workflow"] == "cleanup-intake"
            assert body["units"][0]["metadata"]["require_review"] is True
            assert body["units"][0]["metadata"]["client_name"] == "Acme Plumbing LLC"
            assert body["units"][0]["metadata"]["period"] == "2026-06"
