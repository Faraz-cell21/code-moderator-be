from hashlib import sha256
from io import BytesIO
from zipfile import ZipFile

import pytest

from .archives import ROOT, archive


@pytest.mark.parametrize(
    ("name", "digest"),
    [
        ("ledger-py", "dd6cc95c6617c39198eae737f5b97fecc30c7135a64be6ad4d28b8a1371aa604"),
        ("parcel-ts", "332fc51f0803d3b4bce853ae7a906ebdb1cfae89387f2cae52864a42f3787c52"),
    ],
)
def test_pinned_zip(name: str, digest: str) -> None:
    payload = archive(name)
    assert sha256(payload).hexdigest() == digest
    with ZipFile(BytesIO(payload)) as demo:
        paths = sorted((ROOT / name).iterdir())
        assert demo.namelist() == [path.name for path in paths]
        for path in paths:
            assert demo.read(path.name) == path.read_bytes()
