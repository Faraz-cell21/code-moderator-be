# Sandbox policy and trust boundaries

The API, policy service and isolated runner broker are trusted components. Uploaded data, package scripts, model requests and validation commands are hostile inputs. Protect the original checkout, host kernel, other projects, credentials and network. Containers share a kernel and cannot guarantee containment. Leave execution disabled until isolation tests pass. Use only curated local fixtures for initial execution. Require a dedicated disposable VM or equivalent isolation review before admitting arbitrary code. The public demo never runs uploads.

## Intake before parsing

Stream one ZIP to quarantine. Limit to 50 MiB compressed, 200 MiB expanded, 10,000 entries, depth 20, 2 MiB per source and 100:1 expansion. Enforce actual decompressed bytes while streaming. Reject encrypted or nested archives, links, devices, absolute or drive paths, dot traversal, NUL, backslash tricks, duplicate normalized paths and case collisions. Normalize Unicode, resolve beneath a fresh root and create files exclusively without following links. Ignore supplied modes and Git metadata. Delete quarantine on rejection and publish no partial snapshot.

Apply platform exclusions before ignore rules. Exclude environment files, private keys, vendor bundles and suspect secrets from indexing, logs, traces and prompts. Reject or redact before persistence. Disable Git hooks, filters, submodules, credential helpers, inherited configuration and local transports. Resolve remote identity through a server-side GitHub App binding. Never take a URL, host folder or executable from the model.

## Execution profile

| Boundary | Required enforcement |
| --- | --- |
| Broker | Separate rootless Docker daemon on an isolated runner. Broker alone controls it through an authenticated restricted interface. API, workers, tools and sandboxes have no socket, daemon credentials or privileged mounts. |
| Identity | Pinned allowlisted image digest, UID and GID 10001, drop all capabilities, no new privileges, default seccomp plus enforced host security profile. No devices or shared host namespaces. |
| Capacity | One CPU, 1 GiB memory with no extra swap, 64 PIDs, 120 seconds per command, 600 seconds per attempt, one active attempt per project. Refuse startup when quotas cannot be enforced. |
| Files | Read-only root, no host paths. Use a fresh 512 MiB quota volume for /work and 64 MiB noexec,nosuid,nodev tmpfs for /tmp. No home mount, .git, SSH agent, service tokens or inherited environment. |
| Network | Network none, no DNS, host aliases or external services. No runtime downloads. Build reviewed, hash-pinned dependencies offline from a curated cache with install scripts disabled. Missing dependency means blocked validation. |
| Commands | Map python-ci to fixed python -m pytest -q and node-ci to fixed node --test argv in approved images. No shell interpolation or user flags. Repository tests remain untrusted. Cap combined output at 1 MiB per command, mark truncation and redact before storage. |

## Worktree and cancellation

Broker creates a detached worktree in a private per-attempt clone at the pinned commit. Copy only validated regular files to the volume. Never expose Git control files. Broker applies typed edits within the approved path set using descriptor-relative operations with no symlink following. Freeze a manifest before checks. Validate on a disposable copy. Compare all files, modes, renames, deletions and additions against base. Deny binary changes, links and forbidden paths. Reject any digest mismatch before review or export.

On cancellation revoke tool leases immediately, stop process groups, allow five seconds then kill the container. Capture bounded diagnostics, remove container, volumes, worktree and clone, and record terminal status. A minute-by-minute reaper reconciles expired leases and orphan labels. Alert on any resource remaining after two minutes. Block new execution on that runner until reconciled. Retain only redacted evidence and permitted artifacts.

## Security references

Review the [Docker Engine security model](https://docs.docker.com/engine/security/) before enabling the runner. Treat daemon access as infrastructure privilege.
