from speech_to_speech.accounting.domain.work_objects import AccountingPeriod, ClientRef, EngagementRef
from speech_to_speech.accounting.runtime import AccountingRuntimeContext
from speech_to_speech.accounting.workflows.cleanup_intake import CleanupIntakeWorkflow


def test_cleanup_intake_workflow_builds_prompt_bundle_and_requires_review():
    workflow = CleanupIntakeWorkflow()
    context = AccountingRuntimeContext(
        workflow_id="cleanup-intake",
        product_mode="accounting",
        require_review=True,
        client=ClientRef(client_id="cli_123", legal_name="Acme Plumbing LLC"),
        engagement=EngagementRef(engagement_id="eng_123", service_line="cleanup"),
        accounting_period=AccountingPeriod(year=2026, month=6),
    )

    prompt_bundle = workflow.build_prompt_bundle(context)

    assert workflow.requires_review(context) is True
    assert "cleanup" in prompt_bundle.system_instructions.lower()
    assert "Acme Plumbing LLC" in prompt_bundle.context_summary
    assert "2026-06" in prompt_bundle.context_summary
