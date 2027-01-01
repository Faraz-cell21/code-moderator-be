# PostgreSQL storage contract

The companion schema.sql is reference DDL. Apply changes only through Alembic in Docker. Every table has id uuid primary key default gen_random_uuid() and created_at timestamptz default now(), both required. Time means timestamptz. A table as a type denotes a UUID foreign key to its id. A trailing ? allows null, otherwise require a value. Cascade deletes through owned records. A caret restricts deleting a referenced identity. Use ! for unique keys and + for additional B-tree indexes. Index all foreign keys by leading column and add GIN on lexemes. Use exact cosine search at portfolio scale.

## Revision integrity

Allow one repository per project. Resolve refs once and record the Git commit and source digest. For ZIP imports create a deterministic synthetic commit from the approved sorted manifest with fixed author, time, modes and message. Label the SHA as synthetic. Refuse collisions with a different manifest. Use the snapshot creation time as imported_at. Disallow snapshot updates by trigger. Deny the application role UPDATE on immutable source bytes and DELETE on snapshots. Only the retention role may purge. Keep object keys content-addressed under project and snapshot prefixes.

Enforce composite snapshot keys for file, symbol, index and graph references. In one transaction lock the authorized ancestor chain, verify every project and snapshot binding including all JSON IDs, and enforce matching plan, task, execution and artifact ownership. Require the same index for parent chunks. Resolve polymorphic result_id by job type and stream_id by authorized parent. Never accept these IDs as evidence of access. Read project status from latest jobs. Increment plan version for every task edit and keep approved versions immutable. Append decisions and audit records only.

Insert the job first and link it through analysis_runs.job_id or executions.job_id before committing the 202 response. Verify job type, actor and project in this transaction. Keep the originating job for the lifetime of the resource. A subsequent validation or export gets its own job. Populate jobs.result_id on success only.

## JSONB types

Validate at write and read with the API dictionary. Reject extra properties. Arrays preserve order and contain no nulls. No credentials, full prompts or source in metadata. The following mappings cover all jsonb columns.

| Relation | Column and shape |
| --- | --- |
| projects | settings = Settings |
| code_symbols | metadata = {signature:string, decorators:string[]} |
| code_chunks | metadata = {token_count:int, content_hash:Hash, imports:string[], part:int} |
| dependency_edges | evidence = Evidence |
| analysis_runs | options = AnalysisRequest, summary = {files:int, findings:int, warnings:string[]} |
| findings | evidence = Evidence[], origin = Origin |
| messages | citations = Evidence[], model_metadata = {model:string, provider:string, prompt_version:string} or {} for human messages |
| retrieval_traces | candidates = Candidate[], selected = Evidence[] |
| plans | scope = Scope, constraints_json = string[], finding_ids = UUID[] |
| plan_tasks | scope = Scope, acceptance = Criteria, dependencies = UUID[] of tasks in this plan |
| executions | config = Start |
| jobs | error = Problem |
| idempotency_keys | response = original POST success DTO, never a session |
| agent_runs | usage = {input_tokens:int, output_tokens:int, latency_ms:int}, checkpoint = GraphState with references only |
| tool_events | args_redacted = string[] |
| validation_runs | results = Check[] |
| stream_events | payload = EventData |
| audit_events | metadata_redacted = {request_id:UUID, policy_version:string, outcome:string} |

## Migrations and cleanup

Phase 1 introduces a migration owner separate from runtime. Use one reviewed Alembic head, a migration lock and expand, backfill, verify, switch, contract releases. Test upgrades from empty and prior fixtures, rollback on a copy, plus row and FK checks. Never auto-create tables during API startup. Require a verified backup before irreversible changes. Roll back compatible code first and restore backups for destructive changes.

Archive hides projects immediately, stops active jobs and revokes downloads. Purge after seven days. Daily delete expired sessions, stream events and idempotency rows at 24 hours or sooner on revocation. Keep source, plans and index while active. Retain logs, patches, reports, validation details and traces for 30 days at most, audit metadata for 90 days. Purge validation details with log artifacts and preserve a redacted outcome in audit. Never remove approval evidence while an export is eligible. Expiry blocks export until revalidation. Use a durable deletion job with a manifest, retry orphan cleanup and remove the relational root only after object deletion. Replay deletion records after restore.

## Column dictionary

| Table | Columns beyond id and created_at | Keys |
| --- | --- | --- |
| users | email:text, password_hash:text, status:text | !email |
| sessions | user_id:users, token_digest:text, csrf_digest:text, last_seen_at:time, expires_at:time, revoked_at:time? | !token_digest +expires_at |
| workspaces | owner_user_id:users^, name:text, version:int | !owner_user_id,name |
| workspace_members | workspace_id:workspaces, user_id:users, role:text | !workspace_id,user_id |
| projects | workspace_id:workspaces, name:text, description:text, source_type:text, settings:jsonb, version:int, archived_at:time? | !workspace_id,name +archived_at |
| repositories | project_id:projects, provider:text, owner:text?, name:text, default_branch:text?, credential_ref:text? | !project_id |
| repository_snapshots | repository_id:repositories, commit_sha:text, branch:text?, source_key:text, manifest_hash:text | !repository_id,commit_sha |
| repository_files | snapshot_id:repository_snapshots, path:text, language:text, size_bytes:bigint, content_hash:text, parse_status:text, object_key:text | !snapshot_id,path !snapshot_id,id |
| index_versions | snapshot_id:repository_snapshots, model:text, revision:text, dimensions:int, pipeline:text, status:text | !snapshot_id,model,revision,pipeline !snapshot_id,id |
| code_symbols | snapshot_id:repository_snapshots, file_id:repository_files, qualified_name:text, symbol_type:text, line_start:int, line_end:int, metadata:jsonb | !snapshot_id,id +snapshot_id,qualified_name |
| code_chunks | snapshot_id:repository_snapshots, index_id:index_versions, file_id:repository_files, symbol_id:code_symbols?, parent_id:code_chunks?, chunk_type:text, body:text, line_start:int, line_end:int, metadata:jsonb, lexemes:tsvector, embedding:vector(384)? | !snapshot_id,id +index_id,file_id |
| dependency_nodes | snapshot_id:repository_snapshots, ecosystem:text, package_name:text, declared_version:text?, resolved_version:text?, latest_version:text?, source_file:repository_files | !snapshot_id,id +snapshot_id,package_name |
| dependency_edges | snapshot_id:repository_snapshots, source_node:dependency_nodes, target_node:dependency_nodes, edge_type:text, confidence:real, evidence:jsonb | !snapshot_id,source_node,target_node,edge_type |
| analysis_runs | project_id:projects, job_id:jobs, snapshot_id:repository_snapshots, status:text, profile:text, options:jsonb, started_at:time?, completed_at:time?, summary:jsonb | !job_id +project_id,status |
| findings | analysis_id:analysis_runs, category:text, severity:text, confidence:real, title:text, description:text, status:text, evidence:jsonb, remediation:text, origin:jsonb, note:text, version:int | +analysis_id,severity,status |
| conversations | project_id:projects, snapshot_id:repository_snapshots, user_id:users^, title:text | +project_id,user_id |
| messages | conversation_id:conversations, role:text, content:text, citations:jsonb, model_metadata:jsonb | – |
| retrieval_traces | message_id:messages, index_id:index_versions, query:text, candidates:jsonb, selected:jsonb | !message_id |
| plans | project_id:projects, snapshot_id:repository_snapshots, created_by:users^, goal:text, scope:jsonb, constraints_json:jsonb, finding_ids:jsonb, status:text, version:int | +project_id,status |
| plan_tasks | plan_id:plans, position:int, title:text, goal:text, status:text, risk:text, acceptance:jsonb, dependencies:jsonb, scope:jsonb, validation_profile:text | !plan_id,position |
| executions | task_id:plan_tasks, job_id:jobs, snapshot_id:repository_snapshots, status:text, sandbox_ref:text?, attempt:int, config:jsonb, diff_sha256:text?, started_at:time?, completed_at:time? | !job_id !task_id,attempt +status,created_at |
| jobs | project_id:projects, actor_id:users^, type:text, status:text, progress:int, attempts:int, parent_id:jobs?, result_id:uuid?, error:jsonb?, lease_until:time?, dispatched_at:time? | +status,lease_until |
| idempotency_keys | actor_id:users, route:text, key:uuid, payload_hash:text, http_status:int?, response:jsonb?, expires_at:time | !actor_id,route,key +expires_at |
| agent_runs | job_id:jobs, execution_id:executions?, agent_name:text, status:text, model:text, prompt_version:text, trace_ref:text, usage:jsonb, checkpoint:jsonb | – |
| tool_events | execution_id:executions, agent_run_id:agent_runs?, tool_name:text, args_redacted:jsonb, result_summary:text, status:text, duration_ms:int | – |
| artifacts | project_id:projects, execution_id:executions?, kind:text, object_key:text, checksum:text, size_bytes:bigint, expires_at:time | !object_key +expires_at |
| validation_runs | execution_id:executions, profile:text, status:text, results:jsonb, artifact_id:artifacts?, diff_sha256:text | – |
| approvals | project_id:projects, plan_id:plans?, execution_id:executions?, action:text, decision:text, user_id:users^, reason:text, version:int, diff_sha256:text? | – |
| stream_events | project_id:projects, stream_id:uuid, seq:bigint, event_type:text, payload:jsonb | !stream_id,seq +created_at |
| audit_events | workspace_id:workspaces, actor_id:users^, action:text, resource_type:text, resource_id:uuid, metadata_redacted:jsonb | +workspace_id,created_at |
