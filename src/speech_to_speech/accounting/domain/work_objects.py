from __future__ import annotations

from enum import Enum
from typing import Literal

from pydantic import BaseModel, Field, field_validator


class WorkflowStatus(str, Enum):
    draft = "draft"
    needs_input = "needs_input"
    needs_review = "needs_review"
    approved = "approved"
    rejected = "rejected"
    escalated = "escalated"


class ClientRef(BaseModel):
    client_id: str
    legal_name: str


class EngagementRef(BaseModel):
    engagement_id: str
    service_line: str


class AccountingPeriod(BaseModel):
    year: int
    month: int

    @field_validator("month")
    @classmethod
    def validate_month(cls, value: int) -> int:
        if value < 1 or value > 12:
            raise ValueError("month must be between 1 and 12")
        return value

    @property
    def label(self) -> str:
        return f"{self.year:04d}-{self.month:02d}"


class EvidenceReference(BaseModel):
    source_type: Literal["transcript_span", "attachment", "operator_note"]
    source_id: str
    label: str


class CleanupIntakePacket(BaseModel):
    client: ClientRef
    engagement: EngagementRef
    accounting_period: AccountingPeriod
    cleanup_scope_summary: str
    pain_points: list[str] = Field(default_factory=list)
    evidence: list[EvidenceReference] = Field(default_factory=list)
    workflow_status: WorkflowStatus = WorkflowStatus.needs_review
