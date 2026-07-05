from __future__ import annotations

from speech_to_speech.accounting.workflows.base import AccountingWorkflow, PromptBundle
from speech_to_speech.accounting.runtime import AccountingRuntimeContext


class CleanupIntakeWorkflow(AccountingWorkflow):
    workflow_id: str = "cleanup-intake"
    display_name: str = "Cleanup Intake"

    def build_prompt_bundle(self, context: AccountingRuntimeContext) -> PromptBundle:
        client_name = context.client.legal_name if context.client else "Unknown client"
        period_label = context.accounting_period.label if context.accounting_period else "unknown period"
        return PromptBundle(
            system_instructions=(
                "You are collecting cleanup intake details for an accounting engagement. "
                "Produce a structured cleanup intake artifact, capture blockers, and flag missing evidence."
            ),
            context_summary=f"Client: {client_name} | Period: {period_label} | Workflow: cleanup intake",
        )
