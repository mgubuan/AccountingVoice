from speech_to_speech.accounting.workflows.cleanup_intake import CleanupIntakeWorkflow
from speech_to_speech.accounting.workflows.registry import WorkflowRegistry


def test_registry_returns_cleanup_intake_workflow():
    registry = WorkflowRegistry.with_defaults()

    workflow = registry.get("cleanup-intake")

    assert isinstance(workflow, CleanupIntakeWorkflow)
    assert workflow.workflow_id == "cleanup-intake"
    assert "cleanup" in workflow.display_name.lower()


def test_registry_lists_default_workflows():
    registry = WorkflowRegistry.with_defaults()

    ids = registry.ids()

    assert "cleanup-intake" in ids
