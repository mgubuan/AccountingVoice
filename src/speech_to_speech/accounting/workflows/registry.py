from __future__ import annotations

from speech_to_speech.accounting.workflows.base import AccountingWorkflow
from speech_to_speech.accounting.workflows.cleanup_intake import CleanupIntakeWorkflow


class WorkflowRegistry:
    def __init__(self, workflows: dict[str, AccountingWorkflow]) -> None:
        self._workflows = workflows

    @classmethod
    def with_defaults(cls) -> "WorkflowRegistry":
        cleanup = CleanupIntakeWorkflow()
        return cls({cleanup.workflow_id: cleanup})

    def get(self, workflow_id: str) -> AccountingWorkflow:
        return self._workflows[workflow_id]

    def ids(self) -> list[str]:
        return sorted(self._workflows.keys())
