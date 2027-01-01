"""Package trusted, flat demo directories as data. Never import or run their code."""

from hashlib import sha1, sha256
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile, ZipInfo

ROOT = Path(__file__).parent
IDENTITY = b"Code Moderator <archive@example.invalid> 946684800 +0000"
# Git object IDs, independent of ZIP metadata. Pinned using git mktree / hash-object.
DEMOS = {
    "ledger-py": ("837a338886203377081008aa5bdec27330a9a397", 5),
    "parcel-ts": ("6c9899935ce5cc7980f46c2dbb09aa69f792cca4", 6),
}


def git_id(kind: str, data: bytes) -> bytes:
    header = f"{kind} {len(data)}\0".encode()
    return sha1(header + data, usedforsecurity=False).digest()


def archive(name: str) -> bytes:
    commit_sha, count = DEMOS[name]
    tree = bytearray()
    buffer = BytesIO()
    with ZipFile(buffer, "w") as output:
        paths = sorted((ROOT / name).iterdir())
        if len(paths) != count:
            raise ValueError(f"{name}: unexpected file count")
        for path in paths:
            data = path.read_bytes()
            tree.extend(b"100644 " + path.name.encode() + b"\0" + git_id("blob", data))
            entry = ZipInfo(path.name)  # fixed DOS epoch and no compression
            entry.external_attr = 0o100644 << 16
            output.writestr(entry, data)
    tree_id = git_id("tree", bytes(tree)).hex().encode()
    commit = b"\n".join(
        [
            b"tree " + tree_id,
            b"author " + IDENTITY,
            b"committer " + IDENTITY,
            b"",
            b"Import archive\n",
        ]
    )
    if git_id("commit", commit).hex() != commit_sha:
        raise ValueError(f"{name}: fixture differs from pinned commit {commit_sha}")
    return buffer.getvalue()


if __name__ == "__main__":
    for demo in DEMOS:
        payload = archive(demo)
        target = Path("/out") / f"{demo}.zip"
        target.write_bytes(payload)
        print(sha256(payload).hexdigest(), target.name)
