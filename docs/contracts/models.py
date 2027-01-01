"""Design contracts for Python 3.13 and Pydantic v2. Phase 1 adds pydantic[email]."""
from __future__ import annotations

from typing import Annotated, Literal
from uuid import UUID

from pydantic import (
    AwareDatetime, BaseModel, ConfigDict, EmailStr, Field,
    NonNegativeInt, PositiveInt, SecretStr,
)


class Contract(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)


Role = Literal["owner", "developer", "reviewer", "viewer"]
Source = Literal["archive", "github"]
JobStatus = Literal["queued", "running", "succeeded", "failed", "cancelled", "timed_out"]
ProjectStatus = Literal["new", "processing", "ready", "partially_ready", "failed", "archived"]
Disposition = Literal["open", "dismissed", "resolved"]
Severity = Literal["info", "low", "medium", "high", "critical"]
Depth = Literal["standard", "full"]
Author = Literal["user", "assistant"]
PlanStatus = Literal["generating", "draft", "approved", "rejected", "failed"]
Risk = Literal["low", "medium", "high"]
Runtime = Literal["safe-python", "safe-node"]
CheckName = Literal["python-ci", "node-ci"]
Outcome = Literal["passed", "failed", "skipped", "not_configured", "timed_out", "cancelled"]
ExecutionStatus = Literal["queued", "running", "validating", "ready_for_review", "needs_attention", "failed", "cancelled", "timed_out", "approved", "rejected", "exported"]
NameText = Annotated[str, Field(min_length=1, max_length=120)]
Text = Annotated[str, Field(max_length=2000)]
LongText = Annotated[str, Field(min_length=1, max_length=8000)]
Branch = Annotated[str, Field(min_length=1, max_length=255)]
RepoPath = Annotated[str, Field(min_length=1, max_length=512)]
Hash = Annotated[str, Field(pattern=r"^[a-f0-9]{64}$")]
Sha = Annotated[str, Field(pattern=r"^[a-f0-9]{40}([a-f0-9]{24})?$")]
Paths = Annotated[list[RepoPath], Field(min_length=1, max_length=100)]
Criteria = Annotated[list[NameText], Field(min_length=1, max_length=20)]
Score = Annotated[float, Field(ge=0, le=1)]
Percent = Annotated[int, Field(ge=0, le=100)]
Limit = Annotated[int, Field(ge=1, le=100)]
Window = Annotated[int, Field(ge=1, le=500)]
Iterations = Annotated[int, Field(ge=1, le=4)]
Seconds = Annotated[int, Field(ge=1, le=600)]
Days = Annotated[int, Field(ge=1, le=30)]


class Name(Contract):
    name: NameText


class Version(Contract):
    version: PositiveInt


class Rename(Version):
    name: NameText


class Credentials(Contract):
    email: EmailStr
    password: SecretStr


class Workspace(Name):
    id: UUID
    version: PositiveInt
    role: Role


class Session(Contract):
    user_id: UUID
    email: EmailStr
    memberships: list[Workspace]
    csrf_token: str


class ProjectCreate(Name):
    source_type: Source
    description: Text = ''


class ProjectEdit(Rename):
    description: Text
    default_branch: Branch | None


class Project(ProjectCreate):
    id: UUID
    workspace_id: UUID
    version: PositiveInt
    default_branch: Branch | None
    latest_analysis_id: UUID | None
    status: ProjectStatus


class JobRef(Contract):
    job_id: UUID
    status: JobStatus


class Job(JobRef):
    progress: Percent
    result_id: UUID | None
    error: Problem | None


class Upload(Contract):
    archive: bytes


class Connection(Contract):
    installation_id: PositiveInt
    owner: NameText
    name: NameText


class Repository(Name):
    id: UUID
    owner: NameText
    provider: Source
    default_branch: Branch | None


class Refresh(Contract):
    ref: Branch


class Revision(Contract):
    snapshot_id: UUID


class Snapshot(Revision):
    repository_id: UUID
    commit_sha: Sha
    branch: Branch | None
    imported_at: AwareDatetime


class FileFilter(Contract):
    path: RepoPath | None = None
    language: NameText | None = None


class Lines(Contract):
    line_start: PositiveInt = 1
    count: Window = 100


class SourceFile(Contract):
    id: UUID
    path: RepoPath
    language: str
    parse_status: str
    size_bytes: NonNegativeInt


class Span(Contract):
    line_start: PositiveInt
    line_end: PositiveInt


class Symbol(Span):
    qualified_name: str
    kind: str


class Snippet(Span):
    file_id: UUID
    content: str
    symbols: list[Symbol]


class Evidence(Span):
    snapshot_id: UUID
    commit_sha: Sha
    path: RepoPath
    symbol: str | None
    content_hash: Hash


class AnalysisRequest(Revision):
    analysis_profile: Depth = 'standard'
    include_security_scan: bool = True
    include_dependency_audit: bool = True
    include_architecture_metrics: bool = True


class AnalysisQueued(JobRef):
    analysis_id: UUID


class Analysis(AnalysisQueued):
    snapshot_id: UUID
    progress: Percent
    files: NonNegativeInt
    findings: NonNegativeInt
    warnings: list[str]


class FindingFilter(Contract):
    severity: Severity | None = None
    category: NameText | None = None
    status: Disposition | None = None
    path: RepoPath | None = None


class Annotation(Version):
    status: Disposition
    note: Text


class Finding(Annotation):
    id: UUID
    analysis_id: UUID
    severity: Severity
    category: str
    confidence: Score
    title: str
    description: str
    evidence: list[Evidence]
    remediation: str
    origin: Origin


class Origin(Contract):
    rule_id: str | None
    analyzer_version: str | None
    model: str | None
    provider: str | None


class Edge(Contract):
    source: str
    target: str
    kind: str
    confidence: Score
    evidence: Evidence


class Dependency(Contract):
    ecosystem: str
    package: str
    declared: str
    resolved: str | None
    latest: str | None
    evidence: Evidence


class ConversationCreate(Revision):
    title: NameText


class Conversation(ConversationCreate):
    id: UUID


class Question(Contract):
    content: LongText


class MessageQueued(JobRef):
    message_id: UUID


class Message(Contract):
    id: UUID
    role: Author
    content: str
    citations: list[Evidence]
    created_at: AwareDatetime


class History(Contract):
    conversation: Conversation
    items: list[Message]
    next_cursor: str | None


class Candidate(Contract):
    chunk_id: UUID
    score: float


class Retrieval(Contract):
    candidates: list[Candidate]
    selected: list[Evidence]
    index_id: UUID


class Scope(Contract):
    allowed_paths: Paths
    excluded_paths: list[RepoPath]


class PlanCreate(Revision):
    goal: LongText
    scope: Scope
    constraints: list[Text]
    finding_ids: list[UUID] = []


class PlanQueued(JobRef):
    plan_id: UUID


class PlanEdit(Version):
    goal: LongText
    task_order: list[UUID]


class Plan(PlanCreate):
    id: UUID
    status: PlanStatus
    version: PositiveInt
    task_order: list[UUID]


class Verdict(Contract):
    valid: bool
    issues: list[str]


class TaskEdit(Version):
    title: NameText
    goal: LongText
    scope: Scope
    dependencies: list[UUID]
    risk: Risk
    acceptance_criteria: Criteria
    validation_profile: CheckName


class Task(TaskEdit):
    id: UUID
    plan_id: UUID
    status: str


class Profile(Contract):
    validation_profile: CheckName


class Start(Profile):
    base_commit_sha: Sha
    execution_profile: Runtime
    max_agent_iterations: Iterations = 4
    plan_version: PositiveInt


class ExecutionQueued(JobRef):
    execution_id: UUID


class Execution(Contract):
    id: UUID
    task_id: UUID
    base_commit_sha: Sha
    attempt: PositiveInt
    status: ExecutionStatus
    job_id: UUID


class Digest(Contract):
    diff_sha256: Hash


class Diff(Digest):
    changed_files: list[RepoPath]
    unified_diff: str


class ToolEvent(Contract):
    tool: str
    args_redacted: list[str]
    summary: str
    duration_ms: NonNegativeInt
    status: str


class Check(Profile):
    argv: list[str]
    exit_code: int | None
    duration_ms: NonNegativeInt
    status: Outcome
    summary: str
    artifact_id: UUID | None


class RejectDiff(Digest):
    reason: Text


class Publish(Digest):
    title: NameText
    target_branch: Branch


class Decision(Digest):
    approval_id: UUID
    approved: bool


class Rejection(Version):
    reason: Text


class Settings(Version):
    external_consent: bool
    profiles: list[CheckName]
    max_seconds: Seconds
    retention_days: Days


class Provider(Contract):
    name: str
    enabled: bool
    available: bool
    model: str | None


class Health(Contract):
    status: Literal['ok','unavailable']


class EventData(Contract):
    stage: str
    progress: Percent | None
    message: str | None
    resource_id: UUID | None
    evidence: list[Evidence]


class Event(Contract):
    event_id: PositiveInt
    event_type: str
    timestamp: AwareDatetime
    payload: EventData


class Paging(Contract):
    limit: Limit = 25
    cursor: str | None = None


class Problem(Contract):
    code: str
    message: str
    details: dict[str,list[str]]
    request_id: UUID


class ErrorEnvelope(Contract):
    error: Problem


class Page[T](Contract):
    items: list[T]
    next_cursor: str | None
