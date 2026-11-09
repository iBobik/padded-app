#!/usr/bin/env python3
"""Bounded M002 T003 documentation check; no product execution or native proof.

The immutable pre-edit Git base is intentional: HEAD may already include T003
when the orchestrator verifies it. Receipts retain exact checked bytes outside
the disposable sidecar, not a promise of backup or scratch lifetime.
"""

import hashlib
import json
import os
from pathlib import Path
import re
import resource
import stat
import subprocess
import sys
import tempfile


BASE = "5ffb692d86928ed93f21b9c7dce0b599a3983538"
ARCHIVE = ".project/archive/001-synthetic-walkthrough-and-proof-contracts/research/"
ROOT = Path(__file__).resolve().parents[2]
LIMIT = 262144
LINK = re.compile(r"\[([^\]\n]+)\]\(([^)\s]+)\)")
CLAIMS = (
    ("docs/candidate-audit.md", (
        ("stack S01–S09/S18/S20/S21", "evidence-stack.md", False),)),
    ("docs/foundation-contracts.md", (
        ("`.project/research/evidence-capability-map.md`", "evidence-capability-map.md", True),
        ("`evidence-pitfalls.md`", "evidence-pitfalls.md", True),
        ("`evidence-stack.md`", "evidence-stack.md", True))),
    ("docs/native-proof-gates.md", (
        ("stack research", "evidence-stack.md", False),
        ("lab research", "evidence-domain.md", False))),
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def regular(root, relative):
    """Reject symlink components before reading any declared local input."""
    parts = Path(relative).parts
    require(parts and not Path(relative).is_absolute() and ".." not in parts,
            "unsafe input path: " + relative)
    path = root
    for part in parts:
        path = path / part
        require(not path.is_symlink(), "symlink input: " + relative)
    require(stat.S_ISREG(path.stat().st_mode), "not a regular file: " + relative)
    require(path.stat().st_size <= LIMIT, "oversized input: " + relative)
    return path


def read_local(relative):
    data = regular(ROOT, relative).read_bytes()
    require(len(data) <= LIMIT, "oversized input: " + relative)
    return data


def git(scratch, *args):
    # No global/user Git configuration, hooks, fsmonitor or network commands.
    env = {"PATH": os.defpath, "LC_ALL": "C", "GIT_CONFIG_NOSYSTEM": "1",
           "GIT_CONFIG_GLOBAL": os.devnull, "GIT_TERMINAL_PROMPT": "0"}

    def child_limits():
        resource.setrlimit(resource.RLIMIT_FSIZE, (LIMIT, LIMIT))
        resource.setrlimit(resource.RLIMIT_CORE, (0, 0))

    with tempfile.TemporaryFile(dir=scratch) as out, tempfile.TemporaryFile(dir=scratch) as err:
        result = subprocess.run(
            ["git", "-c", "core.fsmonitor=false", "--no-pager", *args],
            cwd=ROOT, env=env, stdin=subprocess.DEVNULL, stdout=out,
            stderr=err, timeout=10, check=False, preexec_fn=child_limits)
        require(result.returncode == 0, "Git read failed: " + " ".join(args))
        out.seek(0)
        data = out.read(LIMIT + 1)
        require(len(data) <= LIMIT, "oversized Git output")
        return data


def replacement(label, filename, plain):
    old = label if plain else f"[{label}](../.project/research/{filename})"
    new = f"[{label}](../{ARCHIVE}{filename})"
    return old, new


def check_document(name, baseline, current, claims):
    expected = baseline.decode("utf-8")
    for label, filename, plain in claims:
        old, new = replacement(label, filename, plain)
        require(expected.count(old) == 1, "historical citation mismatch: " + name)
        expected = expected.replace(old, new, 1)
    text = current.decode("utf-8")
    require(text == expected, "not exactly the approved location-only change: " + name)
    links = LINK.findall(text)
    for label, filename, _ in claims:
        target = "../" + ARCHIVE + filename
        require(links.count((label, target)) == 1, "missing exact Markdown target: " + name)
        require((ROOT / name).parent.joinpath(target).resolve() == ROOT / ARCHIVE / filename,
                "incorrect relative resolution: " + name)
    require(not any(target.startswith("../.project/research/") for _, target in links),
            "stale active-research target: " + name)
    if name == "docs/native-proof-gates.md":
        for label, target in (("program synthesis D02–D05/D08", "../.project/SYNTHESIS.md"),
                              ("charter", "../.project/CHARTER.md")):
            require(links.count((label, target)) == 1, "active program link changed")


def must_refuse(call, label):
    try:
        call()
    except (ValueError, OSError, UnicodeError):
        return {"case": label, "status": "pass", "observed": "rejected"}
    raise ValueError("negative control accepted: " + label)


def main():
    require(sys.version_info >= (3, 9), "Python >=3.9 required")
    # Do not trust HOME/TMPDIR or accept arbitrary output destinations.
    location = subprocess.run(
        ["/usr/bin/getconf", "DARWIN_USER_TEMP_DIR"], stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=5, check=True,
        env={"PATH": os.defpath, "LC_ALL": "C"}).stdout.decode().strip()
    require(location.startswith("/") and len(location) < 4096, "invalid Darwin scratch")
    scratch = Path(location).resolve() / "opencode"
    require(scratch.is_dir() and scratch.resolve() == scratch,
            "approved OpenCode scratch unavailable or symlinked")
    run = Path(tempfile.mkdtemp(prefix="padded-doc-links-", dir=scratch))
    receipt = {"version": 1, "status": "fail", "base": BASE,
               "scope": "T003 six historical citations; no product/native execution",
               "root": str(ROOT), "inputs": {}, "checks": [], "outputs": {}}

    def retain(relative, data):
        path = run / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("xb") as output:
            output.write(data)
        receipt["outputs"][relative] = digest(data)
        require(path.read_bytes() == data, "retained bytes mismatch")

    try:
        receipt["head"] = git(run, "rev-parse", "HEAD").decode().strip()
        verifier = "Laboratory/Verification/doc_links.py"
        own = read_local(verifier)
        receipt["inputs"][verifier] = digest(own)
        retain("source/" + verifier, own)
        for queue, (name, claims) in enumerate(CLAIMS, 1):
            baseline = git(run, "show", BASE + ":" + name)
            current = read_local(name)
            receipt["inputs"][name] = digest(current)
            retain("source/" + name, current)
            retain("base/" + name, baseline)
            check_document(name, baseline, current, claims)
            receipt["checks"].append({"queue": queue, "status": "pass",
                                      "comparison": "exact approved replacement against Git base"})
            for label, filename, plain in claims:
                old, new = replacement(label, filename, plain)
                stale = current.decode().replace(new, old, 1).encode()
                receipt["checks"].append(must_refuse(
                    lambda: check_document(name, baseline, stale, claims),
                    "queue-%d missing %s" % (queue, filename)))
                archived = ARCHIVE + filename
                data = read_local(archived)
                require(data == git(run, "show", BASE + ":" + archived),
                        "archive changed: " + archived)
                receipt["inputs"][archived] = digest(data)
                if "source/" + archived not in receipt["outputs"]:
                    retain("source/" + archived, data)
            receipt["checks"].append(must_refuse(
                lambda: check_document(name, baseline, current + b"\nchanged gate/pin\n", claims),
                "queue-%d changed non-location bytes" % queue))
        fixture = run / "regular-control.md"
        fixture.write_bytes(b"synthetic regular-file control\n")
        require(regular(run, fixture.name) == fixture, "regular-file positive control")
        receipt["outputs"][fixture.name] = digest(fixture.read_bytes())
        receipt["checks"].append(must_refuse(
            lambda: regular(run, "missing.md"), "missing target"))
        receipt["checks"].append(must_refuse(
            lambda: regular(run, "."), "directory target"))
        receipt["checks"].append(must_refuse(
            lambda: regular(run, "../escape.md"), "traversal target"))
        link = run / "symlink-control.md"
        link.symlink_to(fixture.name)
        try:
            receipt["checks"].append(must_refuse(
                lambda: regular(run, link.name), "symlink target"))
        finally:
            link.unlink()
        receipt["status"] = "pass"
    except (ValueError, OSError, UnicodeError, subprocess.SubprocessError) as error:
        receipt["error"] = str(error)
    payload = (json.dumps(receipt, indent=2, sort_keys=True) + "\n").encode()
    with (run / "receipt.json").open("xb") as output:
        output.write(payload)
    for relative, expected in receipt["outputs"].items():
        require(digest(regular(run, relative).read_bytes()) == expected, "output hash mismatch")
    require((run / "receipt.json").read_bytes() == payload, "receipt write mismatch")
    for path in run.rglob("*"):
        if path.is_file():
            path.chmod(0o400)
    print(json.dumps({"status": receipt["status"], "receipt": str(run / "receipt.json"),
                      "receipt_sha256": digest(payload), "checks": len(receipt["checks"])}))
    return 0 if receipt["status"] == "pass" else 1


if __name__ == "__main__":
    sys.exit(main())
