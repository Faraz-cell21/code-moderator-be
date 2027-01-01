# HTTP contracts

The design covers version 1 under /api/v1. Only the two health routes are scaffolded. The companion models.py defines Pydantic v2 DTOs for eventual adoption by the API. Generate OpenAPI and client types from implemented routes each phase. Fail CI on unreviewed differences.

## Reading a route

Each row inherits these rules. All path slots are required UUIDs. rid identifies a snapshot. Resolve every nested ID through its authorized project. A dash means no body or additional parameters. A question mark introduces query fields. Other inputs are JSON objects except Upload, a single multipart file named archive. Reject unknown keys, duplicate scalars and unexpected bodies. Success returns exactly the named model, with inherited fields flattened. Nullable fields without defaults remain required. Serialize UUIDs as strings and times as UTC RFC 3339.

P allows anonymous access. B allows one atomic first-owner registration on loopback, then closes with 409. U requires a session. M requires membership, D requires owner or developer, O requires owner. Conversation access also requires authorship. Owner alone may cancel execution jobs or obtain patch bytes. Recheck access on each job, stream resume and download. Public demo overrides write permissions.

For every [] response use Page[Item] with Paging query fields in addition to listed filters. History embeds this envelope. Order by created_at then id descending, tasks by position then id ascending. Bind opaque cursors to user, filters, sort and snapshot for 15 minutes. Reject mismatches with 400. Use null at the end. Binary returns a private attachment with length, SHA-256 ETag and application/octet-stream. Never expose a storage URI.

## Write and error rules

Require a UUID Idempotency-Key on every POST except registration, login and logout. Bind actor, route, canonical payload hash and archive digest for 24 hours. Atomically record the response or reservation with the job. Replay identical requests with original status and body. Reject different payloads or pending reservations with 409. PATCH compares version and increments it atomically. DELETE repeats yield 204 for an authorized tombstone. Check Origin on every write and X-CSRF-Token on authenticated writes. Login and registration set the session cookie. Logout clears it.

Every route may return 400 malformed request, 422 invalid input, 429 throttled with Retry-After, 500 internal or 503 unavailable. Protected rows add 401 expired session, 403 denied role or CSRF and 404 missing or inaccessible object. Login adds 401 invalid credentials. All writes add 403 origin or disabled capability, 409 stale version, duplicate or illegal state, 413 size and 415 media type. Errors use ErrorEnvelope, for example {"error":{"code":"invalid_scope","message":"Select a path within this snapshot.","details":{"allowed_paths":["outside scope"]},"request_id":"00000000-0000-4000-8000-000000000001"}}. Readiness uses Health on 503. Never echo submitted secrets.

Cap JSON at 128 KiB and input lists at 100 unless tighter limits apply. Trim required text except passwords and source. Require 12–128 character passwords, nonblank rejection and dismissal reasons, valid Git refs without leading dashes, relative normalized paths, and inclusive 1-based spans within the file. Exclusions win. Enforce ZIP limits in the sandbox policy. Require matching project, SHA, plan version, task dependencies, profile pair and approvals. Return queued for new 202 submissions. Job.result_id resolves to the created resource on success.

## Streams and evidence

SSE means text/event-stream. Set id to a monotonically increasing event_id per stream. Use Appendix B event names plus message.delta, message.evidence, job.succeeded, job.failed, job.cancelled and job.timed_out. Encode Event as JSON data. Heartbeat every 15 seconds. Replay after integer Last-Event-ID for 24 hours. Return 409 for expired offsets before opening, then clients refetch state. Close on terminal state or revoked session. Send only verified evidence and safe summaries. Do not persist raw provider streams.

For evidence navigation, FileFilter.path matches the exact normalized path within the authorized snapshot. Resolve the resulting SourceFile.id before requesting Lines. Never substitute another revision if the path is missing.

Require at least one verified Evidence per finding, exactly one origin (rule with version or model with provider), and no duplicate tasks or missing prerequisites. Reject cyclic task graphs and edits to approved plans. Include renamed and deleted paths in diff checks. Refuse export on stale digest, incomplete validation or missing approval. Consent and configured adapters are both required before external calls.

## Identity and workspaces

| Method and route | Access | Input | Success | Condition |
| --- | --- | --- | --- | --- |
| POST /auth/register | B | Credentials | 201 Session | first owner only |
| POST /auth/login | P | Credentials | 200 Session | rotate cookie |
| POST /auth/logout | U | - | 204 - | revoke session |
| GET /auth/me | U | - | 200 Session | active memberships |
| GET /workspaces | U | - | 200 Workspace[] | memberships only |
| POST /workspaces | U | Name | 201 Workspace | creator owns |
| GET /workspaces/{workspace_id} | M | - | 200 Workspace | – |
| PATCH /workspaces/{workspace_id} | O | Rename | 200 Workspace | current version |

## Projects and repository sources

| Method and route | Access | Input | Success | Condition |
| --- | --- | --- | --- | --- |
| POST /workspaces/{wid}/projects | O | ProjectCreate | 201 Project | – |
| GET /workspaces/{wid}/projects | M | - | 200 Project[] | – |
| GET /projects/{pid} | M | - | 200 Project | – |
| PATCH /projects/{pid} | O | ProjectEdit | 200 Project | – |
| DELETE /projects/{pid} | O | - | 204 - | archive immediately |
| POST /projects/{pid}/repositories/import | O | Upload | 202 JobRef | ZIP multipart |
| POST /projects/{pid}/repositories/github/connect | O | Connection | 201 Repository | opt-in GitHub App |
| DELETE /projects/{pid}/repositories/github/connect | O | - | 204 - | revoke binding |
| GET /projects/{pid}/repositories | M | - | 200 Snapshot[] | – |
| GET /projects/{pid}/repositories/{rid} | M | - | 200 Snapshot | – |
| POST /projects/{pid}/repositories/{rid}/refresh | O | Refresh | 202 JobRef | GitHub only |
| GET /projects/{pid}/repositories/{rid}/files | M | ?FileFilter | 200 SourceFile[] | – |
| GET /projects/{pid}/repositories/{rid}/files/{file_id} | M | ?Lines | 200 Snippet | – |

## Analysis and evidence

| Method and route | Access | Input | Success | Condition |
| --- | --- | --- | --- | --- |
| POST /projects/{pid}/analyses | D | AnalysisRequest | 202 AnalysisQueued | – |
| GET /projects/{pid}/analyses | M | ?Revision | 200 Analysis[] | – |
| GET /analyses/{aid} | M | - | 200 Analysis | – |
| GET /analyses/{aid}/findings | M | ?FindingFilter | 200 Finding[] | – |
| GET /findings/{fid} | M | - | 200 Finding | – |
| PATCH /findings/{fid} | D | Annotation | 200 Finding | reason for dismissal |
| GET /projects/{pid}/architecture | M | ?Revision | 200 Edge[] | – |
| GET /projects/{pid}/dependencies | M | ?Revision | 200 Dependency[] | – |
| POST /analyses/{aid}/reports | D | - | 202 JobRef | completed analysis |
| GET /artifacts/{artifact_id} | M | - | 200 Binary | owner for patches |

## Conversations and retrieval

| Method and route | Access | Input | Success | Condition |
| --- | --- | --- | --- | --- |
| POST /projects/{pid}/conversations | D | ConversationCreate | 201 Conversation | – |
| GET /projects/{pid}/conversations | M | ?Revision | 200 Conversation[] | – |
| GET /conversations/{cid} | M | ?Paging | 200 History | own history |
| POST /conversations/{cid}/messages | D | Question | 202 MessageQueued | own thread |
| GET /conversations/{cid}/stream | M | - | 200 SSE | own thread |
| GET /messages/{mid}/retrieval | M | - | 200 Retrieval | own thread |

## Plans and tasks

| Method and route | Access | Input | Success | Condition |
| --- | --- | --- | --- | --- |
| POST /projects/{pid}/plans | D | PlanCreate | 202 PlanQueued | – |
| GET /projects/{pid}/plans | M | ?Revision | 200 Plan[] | – |
| GET /plans/{plan_id} | M | - | 200 Plan | – |
| PATCH /plans/{plan_id} | D | PlanEdit | 200 Plan | draft only |
| POST /plans/{plan_id}/validate | D | Version | 200 Verdict | DAG and scope |
| POST /plans/{plan_id}/approve | O | Version | 200 Plan | valid draft |
| POST /plans/{plan_id}/reject | O | Rejection | 200 Plan | pending draft |
| GET /plans/{plan_id}/tasks | M | - | 200 Task[] | – |
| PATCH /tasks/{task_id} | D | TaskEdit | 200 Task | draft plan version |

## Execution and human review

| Method and route | Access | Input | Success | Condition |
| --- | --- | --- | --- | --- |
| POST /tasks/{task_id}/executions | O | Start | 202 ExecutionQueued | explicit approval |
| GET /executions/{eid} | M | - | 200 Execution | – |
| POST /executions/{eid}/cancel | O | - | 202 JobRef | active only |
| POST /executions/{eid}/retry | O | Start | 202 ExecutionQueued | new attempt |
| GET /executions/{eid}/events | M | - | 200 SSE | – |
| GET /executions/{eid}/diff | M | - | 200 Diff | – |
| GET /executions/{eid}/tools | M | - | 200 ToolEvent[] | – |
| POST /executions/{eid}/validation | O | Profile | 202 JobRef | approved profile |
| GET /executions/{eid}/validation | M | - | 200 Check[] | – |
| POST /executions/{eid}/review/approve | O | Digest | 200 Decision | reviewable diff |
| POST /executions/{eid}/review/reject | O | RejectDiff | 200 Decision | reviewable diff |
| POST /executions/{eid}/export | O | Digest | 202 JobRef | approved hash |
| POST /executions/{eid}/pull-requests | O | Publish | 202 JobRef | post-MVP only |

## Jobs, policy and health

| Method and route | Access | Input | Success | Condition |
| --- | --- | --- | --- | --- |
| GET /jobs/{job_id} | M | - | 200 Job | – |
| GET /jobs/{job_id}/events | M | - | 200 SSE | – |
| POST /jobs/{job_id}/cancel | D | - | 202 JobRef | own job or owner |
| GET /projects/{pid}/settings | M | - | 200 Settings | – |
| PATCH /projects/{pid}/settings | O | Settings | 200 Settings | tighten limits only |
| GET /settings/providers | U | - | 200 Provider[] | – |
| GET /health/live | P | - | 200 Health | – |
| GET /health/ready | P | - | 200 Health | 503 if unavailable |

## JSON field dictionary

| Model (base) | Fields and types |
| --- | --- |
| Name | name:NameText |
| Version | version:PositiveInt |
| Rename(Version) | name:NameText |
| Credentials | email:EmailStr, password:SecretStr |
| Workspace(Name) | id:UUID, version:PositiveInt, role:Role |
| Session | user_id:UUID, email:EmailStr, memberships:list[Workspace], csrf_token:str |
| ProjectCreate(Name) | source_type:Source, description:Text='' |
| ProjectEdit(Rename) | description:Text, default_branch:Branch\|None |
| Project(ProjectCreate) | id:UUID, workspace_id:UUID, version:PositiveInt, default_branch:Branch\|None, latest_analysis_id:UUID\|None, status:ProjectStatus |
| JobRef | job_id:UUID, status:JobStatus |
| Job(JobRef) | progress:Percent, result_id:UUID\|None, error:Problem\|None |
| Upload | archive:bytes |
| Connection | installation_id:PositiveInt, owner:NameText, name:NameText |
| Repository(Name) | id:UUID, owner:NameText, provider:Source, default_branch:Branch\|None |
| Refresh | ref:Branch |
| Revision | snapshot_id:UUID |
| Snapshot(Revision) | repository_id:UUID, commit_sha:Sha, branch:Branch\|None, imported_at:AwareDatetime |
| FileFilter | path:RepoPath\|None=None, language:NameText\|None=None |
| Lines | line_start:PositiveInt=1, count:Window=100 |
| SourceFile | id:UUID, path:RepoPath, language:str, parse_status:str, size_bytes:NonNegativeInt |
| Span | line_start:PositiveInt, line_end:PositiveInt |
| Symbol(Span) | qualified_name:str, kind:str |
| Snippet(Span) | file_id:UUID, content:str, symbols:list[Symbol] |
| Evidence(Span) | snapshot_id:UUID, commit_sha:Sha, path:RepoPath, symbol:str\|None, content_hash:Hash |
| AnalysisRequest(Revision) | analysis_profile:Depth='standard', include_security_scan:bool=True, include_dependency_audit:bool=True, include_architecture_metrics:bool=True |
| AnalysisQueued(JobRef) | analysis_id:UUID |
| Analysis(AnalysisQueued) | snapshot_id:UUID, progress:Percent, files:NonNegativeInt, findings:NonNegativeInt, warnings:list[str] |
| FindingFilter | severity:Severity\|None=None, category:NameText\|None=None, status:Disposition\|None=None, path:RepoPath\|None=None |
| Annotation(Version) | status:Disposition, note:Text |
| Finding(Annotation) | id:UUID, analysis_id:UUID, severity:Severity, category:str, confidence:Score, title:str, description:str, evidence:list[Evidence], remediation:str, origin:Origin |
| Origin | rule_id:str\|None, analyzer_version:str\|None, model:str\|None, provider:str\|None |
| Edge | source:str, target:str, kind:str, confidence:Score, evidence:Evidence |
| Dependency | ecosystem:str, package:str, declared:str, resolved:str\|None, latest:str\|None, evidence:Evidence |
| ConversationCreate(Revision) | title:NameText |
| Conversation(ConversationCreate) | id:UUID |
| Question | content:LongText |
| MessageQueued(JobRef) | message_id:UUID |
| Message | id:UUID, role:Author, content:str, citations:list[Evidence], created_at:AwareDatetime |
| History | conversation:Conversation, items:list[Message], next_cursor:str\|None |
| Candidate | chunk_id:UUID, score:float |
| Retrieval | candidates:list[Candidate], selected:list[Evidence], index_id:UUID |
| Scope | allowed_paths:Paths, excluded_paths:list[RepoPath] |
| PlanCreate(Revision) | goal:LongText, scope:Scope, constraints:list[Text], finding_ids:list[UUID]=[] |
| PlanQueued(JobRef) | plan_id:UUID |
| PlanEdit(Version) | goal:LongText, task_order:list[UUID] |
| Plan(PlanCreate) | id:UUID, status:PlanStatus, version:PositiveInt, task_order:list[UUID] |
| Verdict | valid:bool, issues:list[str] |
| TaskEdit(Version) | title:NameText, goal:LongText, scope:Scope, dependencies:list[UUID], risk:Risk, acceptance_criteria:Criteria, validation_profile:CheckName |
| Task(TaskEdit) | id:UUID, plan_id:UUID, status:str |
| Profile | validation_profile:CheckName |
| Start(Profile) | base_commit_sha:Sha, execution_profile:Runtime, max_agent_iterations:Iterations=4, plan_version:PositiveInt |
| ExecutionQueued(JobRef) | execution_id:UUID |
| Execution | id:UUID, task_id:UUID, base_commit_sha:Sha, attempt:PositiveInt, status:ExecutionStatus, job_id:UUID |
| Digest | diff_sha256:Hash |
| Diff(Digest) | changed_files:list[RepoPath], unified_diff:str |
| ToolEvent | tool:str, args_redacted:list[str], summary:str, duration_ms:NonNegativeInt, status:str |
| Check(Profile) | argv:list[str], exit_code:int\|None, duration_ms:NonNegativeInt, status:Outcome, summary:str, artifact_id:UUID\|None |
| RejectDiff(Digest) | reason:Text |
| Publish(Digest) | title:NameText, target_branch:Branch |
| Decision(Digest) | approval_id:UUID, approved:bool |
| Rejection(Version) | reason:Text |
| Settings(Version) | external_consent:bool, profiles:list[CheckName], max_seconds:Seconds, retention_days:Days |
| Provider | name:str, enabled:bool, available:bool, model:str\|None |
| Health | status:Literal['ok','unavailable'] |
| EventData | stage:str, progress:Percent\|None, message:str\|None, resource_id:UUID\|None, evidence:list[Evidence] |
| Event | event_id:PositiveInt, event_type:str, timestamp:AwareDatetime, payload:EventData |
| Paging | limit:Limit=25, cursor:str\|None=None |
| Problem | code:str, message:str, details:dict[str,list[str]], request_id:UUID |
| ErrorEnvelope | error:Problem |
| Page[T] | items:list[T], next_cursor:str\|None |

## Types and limits

| Type | Pydantic definition |
| --- | --- |
| Role | Literal["owner", "developer", "reviewer", "viewer"] |
| Source | Literal["archive", "github"] |
| JobStatus | Literal["queued", "running", "succeeded", "failed", "cancelled", "timed_out"] |
| ProjectStatus | Literal["new", "processing", "ready", "partially_ready", "failed", "archived"] |
| Disposition | Literal["open", "dismissed", "resolved"] |
| Severity | Literal["info", "low", "medium", "high", "critical"] |
| Depth | Literal["standard", "full"] |
| Author | Literal["user", "assistant"] |
| PlanStatus | Literal["generating", "draft", "approved", "rejected", "failed"] |
| Risk | Literal["low", "medium", "high"] |
| Runtime | Literal["safe-python", "safe-node"] |
| CheckName | Literal["python-ci", "node-ci"] |
| Outcome | Literal["passed", "failed", "skipped", "not_configured", "timed_out", "cancelled"] |
| ExecutionStatus | Literal["queued", "running", "validating", "ready_for_review", "needs_attention", "failed", "cancelled", "timed_out", "approved", "rejected", "exported"] |
| NameText | Annotated[str, Field(min_length=1, max_length=120)] |
| Text | Annotated[str, Field(max_length=2000)] |
| LongText | Annotated[str, Field(min_length=1, max_length=8000)] |
| Branch | Annotated[str, Field(min_length=1, max_length=255)] |
| RepoPath | Annotated[str, Field(min_length=1, max_length=512)] |
| Hash | Annotated[str, Field(pattern=r"^[a-f0-9]{64}$")] |
| Sha | Annotated[str, Field(pattern=r"^[a-f0-9]{40}([a-f0-9]{24})?$")] |
| Paths | Annotated[list[RepoPath], Field(min_length=1, max_length=100)] |
| Criteria | Annotated[list[NameText], Field(min_length=1, max_length=20)] |
| Score | Annotated[float, Field(ge=0, le=1)] |
| Percent | Annotated[int, Field(ge=0, le=100)] |
| Limit | Annotated[int, Field(ge=1, le=100)] |
| Window | Annotated[int, Field(ge=1, le=500)] |
| Iterations | Annotated[int, Field(ge=1, le=4)] |
| Seconds | Annotated[int, Field(ge=1, le=600)] |
| Days | Annotated[int, Field(ge=1, le=30)] |
