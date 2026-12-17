"""Materialize the pinned Mist sources for SwiftPM. Run as a non-root user."""
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile

REVISION = "e0aed0b87caa443c34ff2e1eead0c6d3ab69e04c"
UPSTREAM = "https://github.com/mottzi/Vapor-Mist.git"
MANIFEST = "883737d626cf3181acc87df46efe908812c4f28d6102a25ea95dec0af2a08f9a"
PATCHED = "fc8ea7c9d11b9a739e4e9b2c7cf38d5da4ccca0084a104529dcb1e7d9898ff30"
VENDOR = Path(__file__).resolve().parent / "Vendor"
DEST = VENDOR / "Vapor-Mist"


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def verify(folder):
    digest = hashlib.sha256()
    require(folder.is_dir() and not folder.is_symlink(), "Expected a local Mist directory")
    for path in sorted(folder.rglob("*")):
        require(not path.is_symlink(), "Unexpected symbolic link")
        if path.is_dir():
            continue
        require(path.is_file(), "Unexpected file type")
        digest.update(path.relative_to(folder).as_posix().encode() + bytes(1))
        digest.update(hashlib.sha256(path.read_bytes()).digest())
    require(digest.hexdigest() == PATCHED, "Mist differs from reviewed sources. No files replaced.")


def prepare():
    require(os.geteuid() != 0, "Run without sudo")
    os.umask(0o077)
    require(not VENDOR.is_symlink(), "Refusing linked vendor directory")
    VENDOR.mkdir(exist_ok=True)
    if os.path.lexists(DEST):
        verify(DEST)
        return
    with tempfile.TemporaryDirectory(dir=VENDOR) as temp:
        out = Path(temp) / "source"
        out.mkdir()
        env = dict(PATH="/usr/bin:/bin", HOME=temp, GIT_CONFIG_NOSYSTEM="1",
                   GIT_CONFIG_GLOBAL="/dev/null", GIT_TERMINAL_PROMPT="0",
                   GIT_ALLOW_PROTOCOL="https")
        def git(*args):
            return subprocess.check_output(
                ["git", "-c", "core.hooksPath=/dev/null", *args],
                cwd=temp, env=env, timeout=180,
            )
        git("init", "--quiet", "--bare")
        git("fetch", "--quiet", "--no-tags", "--depth=1", UPSTREAM, REVISION)
        require(git("rev-parse", "FETCH_HEAD").decode().strip() == REVISION, "Unexpected Mist commit")
        listing = git("ls-tree", "-rz", REVISION, "--", "Package.swift", "Sources", "Tests")
        for item in listing.rstrip(bytes(1)).split(bytes(1)):
            meta, name = item.split(b"\t", 1)
            mode, kind, oid = meta.split()
            path = Path(name.decode())
            require(mode == b"100644" and kind == b"blob" and not path.is_absolute()
                    and ".." not in path.parts, "Unexpected Mist entry")
            dest = out / path
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(git("cat-file", "blob", oid.decode()))
        manifest = out / "Package.swift"
        raw = manifest.read_bytes()
        require(hashlib.sha256(raw).hexdigest() == MANIFEST, "Unreviewed manifest")
        manifest.write_bytes(raw.replace(b'from: "4.3.0"', b'from: "5.1.2"'))
        verify(out)
        require(not os.path.lexists(DEST), "Existing Mist directory")
        out.rename(DEST)


if __name__ == "__main__":
    prepare()
    print("Verified Vapor-Mist", REVISION, "with Swift Crypto 5.x compatibility")
