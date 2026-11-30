#!/usr/bin/env python3

import hashlib
import json
import subprocess
import sys
from pathlib import Path


def git(path, *args):
    return subprocess.run(
        ["git", "-C", str(path), *args],
        capture_output=True,
        text=True,
    )


def origin_is_expected(path):
    result = git(path, "remote", "get-url", "origin")
    return (
        result.returncode == 0
        and result.stdout.strip() in {
            "https://github.com/saghen/blink.cmp.git",
            "https://github.com/saghen/blink.cmp",
        }
    )


lockfile = Path(sys.argv[1])
plugin_dir = Path(sys.argv[2])

locked = json.loads(lockfile.read_text())

failed = []
integrity_issues = []

for name, info in locked.items():
    path = plugin_dir / name

    if not path.is_dir():
        failed.append(f"MISSING: {name}")
        continue

    result = git(path, "rev-parse", "HEAD")

    if result.returncode != 0:
        integrity_issues.append(f"INVALID REPOSITORY: {name}")
        continue

    actual = result.stdout.strip()

    if actual != info["commit"]:
        failed.append(
            f"MISMATCH: {name}: "
            f"expected={info['commit']} actual={actual}"
        )

    status = git(
        path,
        "status",
        "--porcelain",
        "--untracked-files=all",
        "--ignored",
    )

    if status.returncode != 0:
        integrity_issues.append(f"STATUS CHECK FAILED: {name}")
    else:
        allowed_generated = {
            "!! doc/tags",
            "?? doc/tags",
        }

        if name == "blink.cmp":
            release = path / "target/release"
            binary = release / "libblink_cmp_fuzzy.so"
            version = release / "version"
            checksum = release / "libblink_cmp_fuzzy.so.sha256"

            expected = (
                "1b09e702955be4e2565206d8649db674c"
                "cb77477495ed787868f451bf33cea2f"
            )

            if binary.is_file() and version.is_file() and checksum.is_file():
                actual_hash = hashlib.sha256(
                    binary.read_bytes()
                ).hexdigest()

                if (
                    actual_hash == expected
                    and version.read_text().strip() == "v1.10.2"
                    and checksum.read_text().split()[:1] == [expected]
                    and origin_is_expected(path)
                ):
                    allowed_generated.update({
                        "!! target/release/libblink_cmp_fuzzy.so",
                        "!! target/release/libblink_cmp_fuzzy.so.sha256",
                        "!! target/release/version",
                    })

        unexpected = [
            line for line in status.stdout.splitlines()
            if line not in allowed_generated
        ]

        if unexpected:
            integrity_issues.append(f"MODIFIED OR EXTRA FILES: {name}")
            for line in unexpected:
                print(f"  {name}: {line}")

    origin = git(path, "remote", "get-url", "origin")

    if origin.returncode != 0:
        integrity_issues.append(f"MISSING ORIGIN: {name}")

for item in failed + integrity_issues:
    print(item)

print(f"Total plugins: {len(locked)}")
print(f"Missing or mismatched: {len(failed)}")
print(f"Integrity issues: {len(integrity_issues)}")

if integrity_issues:
    sys.exit(2)

sys.exit(1 if failed else 0)
