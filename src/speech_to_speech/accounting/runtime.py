from __future__ import annotations

from pydantic import BaseModel

from speech_to_speech.accounting.domain import AccountingPeriod, ClientRef, EngagementRef


class AccountingRuntimeContext(BaseModel):
    workflow_id: str
    product_mode: str = "accounting"
    require_review: bool = True
    client: ClientRef | None = None
    engagement: EngagementRef | None = None
    accounting_period: AccountingPeriod | None = None
