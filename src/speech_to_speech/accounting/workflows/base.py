from __future__ import annotations

from pydantic import BaseModel

from speech_to_speech.accounting.runtime import AccountingRuntimeContext


class PromptBundle(BaseModel):
    system_instructions: str
    context_summary: str


class AccountingWorkflow(BaseModel):
    workflow_id: str
    display_name: str

    def requires_review(self, context: AccountingRuntimeContext) -> bool:
        return context.require_review

    def build_prompt_bundle(self, context: AccountingRuntimeContext) -> PromptBundle:
        raise NotImplementedError
