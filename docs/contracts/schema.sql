-- Reference design only. Adopt in reviewed Alembic revisions by phase.

CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE users (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    email text NOT NULL,
    password_hash text NOT NULL,
    status text NOT NULL,
    UNIQUE (email)
);

CREATE TABLE sessions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    user_id uuid NOT NULL,
    token_digest text NOT NULL,
    csrf_digest text NOT NULL,
    last_seen_at timestamptz NOT NULL,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    UNIQUE (token_digest),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE INDEX ON sessions (user_id);

CREATE INDEX ON sessions (expires_at);

CREATE TABLE workspaces (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    owner_user_id uuid NOT NULL,
    name text NOT NULL,
    version int NOT NULL,
    UNIQUE (owner_user_id,name),
    FOREIGN KEY (owner_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CHECK (version > 0)
);

CREATE TABLE workspace_members (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    workspace_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text NOT NULL,
    UNIQUE (workspace_id,user_id),
    FOREIGN KEY (workspace_id) REFERENCES workspaces(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CHECK (role IN ('owner','developer','reviewer','viewer'))
);

CREATE INDEX ON workspace_members (user_id);

CREATE TABLE projects (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    workspace_id uuid NOT NULL,
    name text NOT NULL,
    description text NOT NULL,
    source_type text NOT NULL,
    settings jsonb NOT NULL,
    version int NOT NULL,
    archived_at timestamptz,
    UNIQUE (workspace_id,name),
    FOREIGN KEY (workspace_id) REFERENCES workspaces(id) ON DELETE CASCADE,
    CHECK (version > 0)
);

CREATE INDEX ON projects (archived_at);

CREATE TABLE repositories (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    provider text NOT NULL,
    owner text,
    name text NOT NULL,
    default_branch text,
    credential_ref text,
    UNIQUE (project_id),
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
);

CREATE TABLE repository_snapshots (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    repository_id uuid NOT NULL,
    commit_sha text NOT NULL,
    branch text,
    source_key text NOT NULL,
    manifest_hash text NOT NULL,
    UNIQUE (repository_id,commit_sha),
    FOREIGN KEY (repository_id) REFERENCES repositories(id) ON DELETE CASCADE,
    CHECK (commit_sha ~ '^[0-9a-f]{40}([0-9a-f]{24})?$')
);

CREATE TABLE repository_files (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    snapshot_id uuid NOT NULL,
    path text NOT NULL,
    language text NOT NULL,
    size_bytes bigint NOT NULL,
    content_hash text NOT NULL,
    parse_status text NOT NULL,
    object_key text NOT NULL,
    UNIQUE (snapshot_id,path),
    UNIQUE (snapshot_id,id),
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    CHECK (size_bytes >= 0)
);

CREATE TABLE index_versions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    snapshot_id uuid NOT NULL,
    model text NOT NULL,
    revision text NOT NULL,
    dimensions int NOT NULL,
    pipeline text NOT NULL,
    status text NOT NULL,
    UNIQUE (snapshot_id,model,revision,pipeline),
    UNIQUE (snapshot_id,id),
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    CHECK (dimensions = 384)
);

CREATE TABLE code_symbols (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    snapshot_id uuid NOT NULL,
    file_id uuid NOT NULL,
    qualified_name text NOT NULL,
    symbol_type text NOT NULL,
    line_start int NOT NULL,
    line_end int NOT NULL,
    metadata jsonb NOT NULL,
    UNIQUE (snapshot_id,id),
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,file_id) REFERENCES repository_files(snapshot_id,id) ON DELETE CASCADE,
    CHECK (line_start >= 1 AND line_end >= line_start)
);

CREATE INDEX ON code_symbols (file_id);

CREATE INDEX ON code_symbols (snapshot_id,qualified_name);

CREATE TABLE code_chunks (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    snapshot_id uuid NOT NULL,
    index_id uuid NOT NULL,
    file_id uuid NOT NULL,
    symbol_id uuid,
    parent_id uuid,
    chunk_type text NOT NULL,
    body text NOT NULL,
    line_start int NOT NULL,
    line_end int NOT NULL,
    metadata jsonb NOT NULL,
    lexemes tsvector NOT NULL,
    embedding vector(384),
    UNIQUE (snapshot_id,id),
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,index_id) REFERENCES index_versions(snapshot_id,id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,file_id) REFERENCES repository_files(snapshot_id,id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,symbol_id) REFERENCES code_symbols(snapshot_id,id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,parent_id) REFERENCES code_chunks(snapshot_id,id) ON DELETE CASCADE,
    CHECK (line_start >= 1 AND line_end >= line_start)
);

CREATE INDEX ON code_chunks (index_id);

CREATE INDEX ON code_chunks (file_id);

CREATE INDEX ON code_chunks (symbol_id);

CREATE INDEX ON code_chunks (parent_id);

CREATE INDEX ON code_chunks (index_id,file_id);

CREATE TABLE dependency_nodes (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    snapshot_id uuid NOT NULL,
    ecosystem text NOT NULL,
    package_name text NOT NULL,
    declared_version text,
    resolved_version text,
    latest_version text,
    source_file uuid NOT NULL,
    UNIQUE (snapshot_id,id),
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,source_file) REFERENCES repository_files(snapshot_id,id) ON DELETE CASCADE
);

CREATE INDEX ON dependency_nodes (source_file);

CREATE INDEX ON dependency_nodes (snapshot_id,package_name);

CREATE TABLE dependency_edges (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    snapshot_id uuid NOT NULL,
    source_node uuid NOT NULL,
    target_node uuid NOT NULL,
    edge_type text NOT NULL,
    confidence real NOT NULL,
    evidence jsonb NOT NULL,
    UNIQUE (snapshot_id,source_node,target_node,edge_type),
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,source_node) REFERENCES dependency_nodes(snapshot_id,id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id,target_node) REFERENCES dependency_nodes(snapshot_id,id) ON DELETE CASCADE,
    CHECK (confidence BETWEEN 0 AND 1)
);

CREATE INDEX ON dependency_edges (source_node);

CREATE INDEX ON dependency_edges (target_node);

CREATE TABLE analysis_runs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    snapshot_id uuid NOT NULL,
    status text NOT NULL,
    profile text NOT NULL,
    options jsonb NOT NULL,
    started_at timestamptz,
    completed_at timestamptz,
    summary jsonb NOT NULL,
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE
);

CREATE INDEX ON analysis_runs (project_id);

CREATE INDEX ON analysis_runs (snapshot_id);

CREATE INDEX ON analysis_runs (project_id,status);

CREATE TABLE findings (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    analysis_id uuid NOT NULL,
    category text NOT NULL,
    severity text NOT NULL,
    confidence real NOT NULL,
    title text NOT NULL,
    description text NOT NULL,
    status text NOT NULL,
    evidence jsonb NOT NULL,
    remediation text NOT NULL,
    origin jsonb NOT NULL,
    note text NOT NULL,
    version int NOT NULL,
    FOREIGN KEY (analysis_id) REFERENCES analysis_runs(id) ON DELETE CASCADE,
    CHECK (confidence BETWEEN 0 AND 1),
    CHECK (version > 0)
);

CREATE INDEX ON findings (analysis_id);

CREATE INDEX ON findings (analysis_id,severity,status);

CREATE TABLE conversations (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    snapshot_id uuid NOT NULL,
    user_id uuid NOT NULL,
    title text NOT NULL,
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT
);

CREATE INDEX ON conversations (project_id);

CREATE INDEX ON conversations (snapshot_id);

CREATE INDEX ON conversations (user_id);

CREATE INDEX ON conversations (project_id,user_id);

CREATE TABLE messages (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    conversation_id uuid NOT NULL,
    role text NOT NULL,
    content text NOT NULL,
    citations jsonb NOT NULL,
    model_metadata jsonb NOT NULL,
    FOREIGN KEY (conversation_id) REFERENCES conversations(id) ON DELETE CASCADE
);

CREATE INDEX ON messages (conversation_id);

CREATE TABLE retrieval_traces (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    message_id uuid NOT NULL,
    index_id uuid NOT NULL,
    query text NOT NULL,
    candidates jsonb NOT NULL,
    selected jsonb NOT NULL,
    UNIQUE (message_id),
    FOREIGN KEY (message_id) REFERENCES messages(id) ON DELETE CASCADE,
    FOREIGN KEY (index_id) REFERENCES index_versions(id) ON DELETE CASCADE
);

CREATE INDEX ON retrieval_traces (index_id);

CREATE TABLE plans (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    snapshot_id uuid NOT NULL,
    created_by uuid NOT NULL,
    goal text NOT NULL,
    scope jsonb NOT NULL,
    constraints_json jsonb NOT NULL,
    finding_ids jsonb NOT NULL,
    status text NOT NULL,
    version int NOT NULL,
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE RESTRICT,
    CHECK (version > 0)
);

CREATE INDEX ON plans (project_id);

CREATE INDEX ON plans (snapshot_id);

CREATE INDEX ON plans (created_by);

CREATE INDEX ON plans (project_id,status);

CREATE TABLE plan_tasks (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    plan_id uuid NOT NULL,
    position int NOT NULL,
    title text NOT NULL,
    goal text NOT NULL,
    status text NOT NULL,
    risk text NOT NULL,
    acceptance jsonb NOT NULL,
    dependencies jsonb NOT NULL,
    scope jsonb NOT NULL,
    validation_profile text NOT NULL,
    UNIQUE (plan_id,position),
    FOREIGN KEY (plan_id) REFERENCES plans(id) ON DELETE CASCADE,
    CHECK (position >= 0)
);

CREATE TABLE executions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    task_id uuid NOT NULL,
    snapshot_id uuid NOT NULL,
    status text NOT NULL,
    sandbox_ref text,
    attempt int NOT NULL,
    config jsonb NOT NULL,
    diff_sha256 text,
    started_at timestamptz,
    completed_at timestamptz,
    UNIQUE (task_id,attempt),
    FOREIGN KEY (task_id) REFERENCES plan_tasks(id) ON DELETE CASCADE,
    FOREIGN KEY (snapshot_id) REFERENCES repository_snapshots(id) ON DELETE CASCADE,
    CHECK (attempt > 0)
);

CREATE INDEX ON executions (snapshot_id);

CREATE INDEX ON executions (status,created_at);

CREATE TABLE jobs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    type text NOT NULL,
    status text NOT NULL,
    progress int NOT NULL,
    attempts int NOT NULL,
    parent_id uuid,
    result_id uuid,
    error jsonb,
    lease_until timestamptz,
    dispatched_at timestamptz,
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (actor_id) REFERENCES users(id) ON DELETE RESTRICT,
    FOREIGN KEY (parent_id) REFERENCES jobs(id) ON DELETE CASCADE,
    CHECK (progress BETWEEN 0 AND 100 AND attempts >= 0)
);

CREATE INDEX ON jobs (project_id);

CREATE INDEX ON jobs (actor_id);

CREATE INDEX ON jobs (parent_id);

CREATE INDEX ON jobs (status,lease_until);

-- The resource and its originating job are created in the same transaction.
ALTER TABLE analysis_runs ADD COLUMN job_id uuid NOT NULL UNIQUE REFERENCES jobs(id) ON DELETE CASCADE;
ALTER TABLE executions ADD COLUMN job_id uuid NOT NULL UNIQUE REFERENCES jobs(id) ON DELETE CASCADE;

CREATE TABLE idempotency_keys (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    actor_id uuid NOT NULL,
    route text NOT NULL,
    key uuid NOT NULL,
    payload_hash text NOT NULL,
    http_status int,
    response jsonb,
    expires_at timestamptz NOT NULL,
    UNIQUE (actor_id,route,key),
    FOREIGN KEY (actor_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE INDEX ON idempotency_keys (expires_at);

CREATE TABLE agent_runs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    job_id uuid NOT NULL,
    execution_id uuid,
    agent_name text NOT NULL,
    status text NOT NULL,
    model text NOT NULL,
    prompt_version text NOT NULL,
    trace_ref text NOT NULL,
    usage jsonb NOT NULL,
    checkpoint jsonb NOT NULL,
    FOREIGN KEY (job_id) REFERENCES jobs(id) ON DELETE CASCADE,
    FOREIGN KEY (execution_id) REFERENCES executions(id) ON DELETE CASCADE
);

CREATE INDEX ON agent_runs (job_id);

CREATE INDEX ON agent_runs (execution_id);

CREATE TABLE tool_events (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    execution_id uuid NOT NULL,
    agent_run_id uuid,
    tool_name text NOT NULL,
    args_redacted jsonb NOT NULL,
    result_summary text NOT NULL,
    status text NOT NULL,
    duration_ms int NOT NULL,
    FOREIGN KEY (execution_id) REFERENCES executions(id) ON DELETE CASCADE,
    FOREIGN KEY (agent_run_id) REFERENCES agent_runs(id) ON DELETE CASCADE,
    CHECK (duration_ms >= 0)
);

CREATE INDEX ON tool_events (execution_id);

CREATE INDEX ON tool_events (agent_run_id);

CREATE TABLE artifacts (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    execution_id uuid,
    kind text NOT NULL,
    object_key text NOT NULL,
    checksum text NOT NULL,
    size_bytes bigint NOT NULL,
    expires_at timestamptz NOT NULL,
    UNIQUE (object_key),
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (execution_id) REFERENCES executions(id) ON DELETE CASCADE,
    CHECK (size_bytes >= 0)
);

CREATE INDEX ON artifacts (project_id);

CREATE INDEX ON artifacts (execution_id);

CREATE INDEX ON artifacts (expires_at);

CREATE TABLE validation_runs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    execution_id uuid NOT NULL,
    profile text NOT NULL,
    status text NOT NULL,
    results jsonb NOT NULL,
    artifact_id uuid,
    diff_sha256 text NOT NULL,
    FOREIGN KEY (execution_id) REFERENCES executions(id) ON DELETE CASCADE,
    FOREIGN KEY (artifact_id) REFERENCES artifacts(id) ON DELETE CASCADE
);

CREATE INDEX ON validation_runs (execution_id);

CREATE INDEX ON validation_runs (artifact_id);

CREATE TABLE approvals (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    plan_id uuid,
    execution_id uuid,
    action text NOT NULL,
    decision text NOT NULL,
    user_id uuid NOT NULL,
    reason text NOT NULL,
    version int NOT NULL,
    diff_sha256 text,
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (plan_id) REFERENCES plans(id) ON DELETE CASCADE,
    FOREIGN KEY (execution_id) REFERENCES executions(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CHECK (num_nonnulls(plan_id, execution_id) = 1),
    CHECK (version > 0)
);

CREATE INDEX ON approvals (project_id);

CREATE INDEX ON approvals (plan_id);

CREATE INDEX ON approvals (execution_id);

CREATE INDEX ON approvals (user_id);

CREATE TABLE stream_events (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    project_id uuid NOT NULL,
    stream_id uuid NOT NULL,
    seq bigint NOT NULL,
    event_type text NOT NULL,
    payload jsonb NOT NULL,
    UNIQUE (stream_id,seq),
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
);

CREATE INDEX ON stream_events (project_id);

CREATE INDEX ON stream_events (created_at);

CREATE TABLE audit_events (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    workspace_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    action text NOT NULL,
    resource_type text NOT NULL,
    resource_id uuid NOT NULL,
    metadata_redacted jsonb NOT NULL,
    FOREIGN KEY (workspace_id) REFERENCES workspaces(id) ON DELETE CASCADE,
    FOREIGN KEY (actor_id) REFERENCES users(id) ON DELETE RESTRICT
);

CREATE INDEX ON audit_events (workspace_id);

CREATE INDEX ON audit_events (actor_id);

CREATE INDEX ON audit_events (workspace_id,created_at);

CREATE INDEX ON code_chunks USING gin (lexemes);
CREATE UNIQUE INDEX one_ready_index ON index_versions (snapshot_id) WHERE status = 'ready';

CREATE FUNCTION refuse_snapshot_update() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'Create a new immutable repository snapshot';
END;
$$;
CREATE TRIGGER immutable_snapshot BEFORE UPDATE ON repository_snapshots
FOR EACH ROW EXECUTE FUNCTION refuse_snapshot_update();
