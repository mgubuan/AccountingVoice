from openai.types.realtime.session_update_event import SessionUpdateEvent

from speech_to_speech.api.openai_realtime.runtime_config import RuntimeConfig


def _parse_session(**session_fields):
    session_fields.setdefault("type", "realtime")
    evt = SessionUpdateEvent.model_validate(
        {
            "type": "session.update",
            "session": session_fields,
        }
    )
    return evt.session


def test_runtime_config_tracks_accounting_workflow_context():
    cfg = RuntimeConfig()

    cfg.apply_session_update(
        _parse_session(
            instructions="Collect cleanup details",
            metadata={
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
        )
    )

    assert cfg.accounting is not None
    assert cfg.accounting.product_mode == "accounting"
    assert cfg.accounting.workflow_id == "cleanup-intake"
    assert cfg.accounting.require_review is True
    assert cfg.accounting.client.client_id == "cli_123"
    assert cfg.accounting.accounting_period.month == 6


def test_runtime_config_preserves_existing_accounting_context_on_partial_update():
    cfg = RuntimeConfig()
    cfg.apply_session_update(
        _parse_session(
            metadata={
                "product_mode": "accounting",
                "accounting_workflow": "cleanup-intake",
                "client_id": "cli_123",
                "client_name": "Acme Plumbing LLC",
                "period_year": "2026",
                "period_month": "6",
            },
        )
    )

    cfg.apply_session_update(
        _parse_session(
            metadata={
                "accounting_workflow": "document-chase",
            },
        )
    )

    assert cfg.accounting.workflow_id == "document-chase"
    assert cfg.accounting.client.legal_name == "Acme Plumbing LLC"
    assert cfg.accounting.accounting_period.year == 2026
