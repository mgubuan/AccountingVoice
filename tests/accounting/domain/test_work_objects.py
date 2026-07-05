from speech_to_speech.accounting.domain.work_objects import (
    AccountingPeriod,
    CleanupIntakePacket,
    ClientRef,
    EngagementRef,
    EvidenceReference,
    WorkflowStatus,
)


def test_cleanup_intake_packet_requires_core_accounting_fields():
    packet = CleanupIntakePacket(
        client=ClientRef(client_id="cli_123", legal_name="Acme Plumbing LLC"),
        engagement=EngagementRef(engagement_id="eng_123", service_line="monthly-bookkeeping"),
        accounting_period=AccountingPeriod(year=2026, month=6),
        cleanup_scope_summary="Books are behind and bank recs are incomplete.",
        pain_points=["missing bank statements", "uncategorized transactions"],
        evidence=[
            EvidenceReference(
                source_type="transcript_span",
                source_id="span_1",
                label="client explained missing statements",
            )
        ],
    )

    assert packet.workflow_status == WorkflowStatus.needs_review
    assert packet.client.legal_name == "Acme Plumbing LLC"
    assert packet.accounting_period.month == 6
    assert packet.evidence[0].source_type == "transcript_span"


def test_accounting_period_rejects_invalid_month():
    try:
        AccountingPeriod(year=2026, month=13)
    except ValueError as exc:
        assert "month" in str(exc).lower()
    else:
        raise AssertionError("Expected invalid month to raise ValueError")
