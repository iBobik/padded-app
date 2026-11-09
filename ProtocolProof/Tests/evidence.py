"""Local-only evidence producer/validator. Standard library; no candidate imports.

Review this file and the snapshotted source before invoking verify.sh. This is
not an OS sandbox/security certification. Only fixed installed-tool commands and
the original minimal executable are launched; no network operation is defined.
"""
import argparse
import copy
import datetime
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import resource
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import uuid

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parent
REQUIRED = set("""empty-header short-header bad-magic bad-version unsolicited-encoding
zero-width zero-height excess-width excess-height pixel-overflow byte-overflow
output-limit length-limit truncated-payload extra-payload oversized-input truncated-rows
zero-rows excess-rows truncated-row-header row-output-bound truncated-row trailing-output
valid-pixel valid-two-rows invalid-server invalid-auth invalid-proof missing-proof downgrade
console-fallback anonymous-fallback error-fallback valid-symbolic-policy""".split())
FIELDS = {"schemaVersion", "runID", "startedAt", "finishedAt", "reviewedRevision",
          "codeKind", "code", "artifacts", "dependencies", "cases", "upstreamExecuted",
          "openBlockers", "status"}
DIGEST = re.compile(r"^[0-9a-f]{64}$")
BLOCKERS = [
    "No upstream implementation executed or accepted; local model only.",
    "LibVNC 0.9.15 Tight decoder advisories unresolved; C-fork patch status unknown.",
    "Candidate M2/server proof, downgrade, console/error fallback and key export unresolved.",
    "Exact candidate artifact/transitive/codec/license closure not accepted.",
    "Native connection-bound endpoint, GUID/GUI/display/actual-stream proof outstanding.",
    "Physical quality thresholds, signed input consent/policy and deferred VM gates outstanding."
]


def now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def write_json(path, value):
    with path.open("x", encoding="utf-8") as stream:
        json.dump(value, stream, indent=2, sort_keys=True)
        stream.write("\n")


def regular(root, value):
    if not isinstance(value, str) or not value or "\\" in value:
        raise ValueError("invalid relative path")
    p = PurePosixPath(value)
    if p.is_absolute() or any(x in ("", ".", "..") for x in value.split("/")):
        raise ValueError("path traversal")
    current = root
    if any(p.is_symlink() for p in (root, *root.parents)):
        raise ValueError("symlink root")
    for part in p.parts:
        current = current / part
        if current.is_symlink():
            raise ValueError("symlink component")
    if not current.is_file():
        raise ValueError("missing regular file")
    return current


def load_json(path):
    def unique(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError("duplicate JSON key")
            result[key] = value
        return result
    if path.stat().st_size > 2_000_000:
        raise ValueError("oversized JSON")
    return json.loads(path.read_text(), object_pairs_hook=unique)


def validate(root, receipt):
    """Strict seam validation, including every referenced file hash, not just schema."""
    if not isinstance(receipt, dict) or set(receipt) != FIELDS:
        raise ValueError("receipt fields")
    if type(receipt["schemaVersion"]) is not int or receipt["schemaVersion"] != 1:
        raise ValueError("unknown schema")
    for key in ("runID", "startedAt", "finishedAt", "reviewedRevision"):
        if not isinstance(receipt[key], str) or not receipt[key]:
            raise ValueError("missing identity")
    for key in ("startedAt", "finishedAt"):
        if datetime.datetime.fromisoformat(receipt[key]).tzinfo is None:
            raise ValueError("timestamp timezone")
    if receipt["finishedAt"] < receipt["startedAt"]:
        raise ValueError("timestamp order")
    if not re.fullmatch(r"[0-9a-f]{40}", receipt["reviewedRevision"]):
        raise ValueError("revision")
    if receipt["codeKind"] not in ("local-model", "reviewed-slice"):
        raise ValueError("code kind")
    if type(receipt["upstreamExecuted"]) is not bool:
        raise ValueError("upstream marker")
    if receipt["codeKind"] == "local-model" and receipt["upstreamExecuted"]:
        raise ValueError("false upstream claim")
    if receipt["status"] not in ("pass", "fail", "blocked"):
        raise ValueError("status")
    seen = set()
    for field in ("code", "artifacts"):
        if not isinstance(receipt[field], list) or not receipt[field]:
            raise ValueError("missing evidence")
        for item in receipt[field]:
            if not isinstance(item, dict) or set(item) != {"path", "sha256"}:
                raise ValueError("file record")
            if not isinstance(item["sha256"], str) or not DIGEST.fullmatch(item["sha256"]):
                raise ValueError("digest syntax")
            path = regular(root, item["path"])
            if item["path"] in seen or digest(path) != item["sha256"]:
                raise ValueError("duplicate or tampered evidence")
            seen.add(item["path"])
    if not isinstance(receipt["dependencies"], list) or not receipt["dependencies"]:
        raise ValueError("dependencies")
    for dep in receipt["dependencies"]:
        if not isinstance(dep, dict) or set(dep) != {"name", "version", "provenance"} or not all(
                isinstance(x, str) and x for x in dep.values()):
            raise ValueError("dependency record")
    if not isinstance(receipt["openBlockers"], list) or not receipt["openBlockers"] or not all(
            isinstance(x, str) and x for x in receipt["openBlockers"]):
        raise ValueError("blockers")
    if not isinstance(receipt["cases"], list):
        raise ValueError("cases")
    ids = set()
    results = []
    for case in receipt["cases"]:
        if not isinstance(case, dict) or set(case) != {
                "id", "inputPath", "inputSHA256", "expected", "observed", "result"}:
            raise ValueError("case fields")
        if not all(isinstance(x, str) and x for x in case.values()):
            raise ValueError("case value")
        if case["id"] in ids or case["result"] not in ("pass", "fail", "blocked"):
            raise ValueError("case identity/result")
        ids.add(case["id"])
        if not DIGEST.fullmatch(case["inputSHA256"]) or digest(regular(root, case["inputPath"])) != case["inputSHA256"]:
            raise ValueError("case input hash")
        if case["result"] == "pass" and case["expected"] != case["observed"]:
            raise ValueError("false case pass")
        results.append(case["result"])
    if receipt["status"] == "pass" and (not results or any(x != "pass" for x in results)):
        raise ValueError("false run pass")
    if receipt["status"] == "fail" and "fail" not in results:
        raise ValueError("missing failure")
    return True


def limits():
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    resource.setrlimit(resource.RLIMIT_CPU, (300, 300))
    resource.setrlimit(resource.RLIMIT_FSIZE, (256 * 1024 * 1024, 256 * 1024 * 1024))
    resource.setrlimit(resource.RLIMIT_NOFILE, (256, 256))


def command(args, root, env, log, timeout):
    # A new process group is killed on timeout AND after normal leader exit,
    # including interrupted/error paths, so no compiler/test children survive.
    started = time.monotonic()
    code = None
    with log.open("xb") as output:
        child = subprocess.Popen(args, cwd=root, env=env, stdout=output,
                                 stderr=subprocess.STDOUT, start_new_session=True,
                                 preexec_fn=limits)
        try:
            code = child.wait(timeout=timeout)
        finally:
            try:
                os.killpg(child.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            child.wait()
            write_json(log.with_suffix(".command.json"), {
                "arguments": args, "exitCode": child.returncode, "processGroupID": child.pid,
                "wallLimitSeconds": timeout, "elapsedSeconds": time.monotonic() - started,
                "processGroupCleaned": True,
                "limits": {"cpuSeconds": 300, "fileBytes": 256 * 1024 * 1024, "openFiles": 256},
                "environment": env})
    if log.stat().st_size > 16 * 1024 * 1024:
        raise ValueError("log bound exceeded")
    return code


def record(root, path):
    return {"path": path.relative_to(root).as_posix(), "sha256": digest(path)}


def source_paths():
    files = [ROOT / "Package.swift", ROOT / "verify.sh", ROOT / "receipt-schema.json"]
    for folder in ("Sources", "Tests", "Fixtures"):
        files.extend(p for p in (ROOT / folder).rglob("*") if p.is_file())
    files.extend(REPO / "docs" / x for x in (
        "candidate-audit.md", "native-proof-gates.md", "proof-provenance.json"))
    files = sorted(set(files))
    for p in files:
        regular(REPO, p.relative_to(REPO).as_posix())
    if len(files) > 40 or sum(p.stat().st_size for p in files) > 256 * 1024:
        raise ValueError("reviewed source set exceeded")
    return files


def snapshot(root, sources):
    records = []
    for source in sources:
        target = root / "code" / source.relative_to(REPO)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
        records.append(record(root, target))
    return records


def adversarial_validation(root, receipt):
    """Exercise consumer refusal without altering any original run evidence."""
    checks = []
    def reject(name, altered):
        try:
            validate(root, altered)
        except (ValueError, OSError, TypeError, KeyError):
            checks.append({"id": name, "result": "pass"})
        else:
            raise ValueError("validator accepted " + name)
    for name, key, value in (("unknown-version", "schemaVersion", 2),
                             ("malformed", "cases", "invalid"),
                             ("missing-evidence", "artifacts", []),
                             ("empty-green-run", "cases", []),
                             ("false-upstream", "upstreamExecuted", True)):
        altered = copy.deepcopy(receipt)
        altered[key] = value
        reject(name, altered)
    for name, path in (("traversal", "../receipt.json"), ("absolute", "/etc/hosts"),
                       ("missing", "not-present"), ("symlink", "validation-link")):
        altered = copy.deepcopy(receipt)
        altered["artifacts"][0]["path"] = path
        if name == "symlink":
            (root / path).symlink_to(receipt["artifacts"][0]["path"])
        try:
            reject(name, altered)
        finally:
            if name == "symlink":
                (root / path).unlink()
    altered = copy.deepcopy(receipt)
    altered["artifacts"][0]["sha256"] = "0" * 64
    reject("tampered-hash", altered)
    altered = copy.deepcopy(receipt)
    altered["cases"][0]["inputSHA256"] = "0" * 64
    reject("tampered-input", altered)
    # Exercise actual tampered bytes, not only altered digest fields.
    tampered = root / "validation-tampered.json"
    write_json(tampered, {"changed": True})
    try:
        altered = copy.deepcopy(receipt)
        altered["artifacts"][0]["path"] = tampered.name
        reject("tampered-file-bytes", altered)
    finally:
        tampered.unlink()
    malformed = root / "validation-duplicate.json"
    with malformed.open("x") as stream:
        stream.write('{"schemaVersion":1,"schemaVersion":2}')
    try:
        try:
            load_json(malformed)
        except ValueError:
            checks.append({"id": "duplicate-json-key", "result": "pass"})
        else:
            raise ValueError("validator accepted duplicate JSON key")
    finally:
        malformed.unlink()
    return checks


def execute_cases(root, executable, fixtures, env):
    (root / "inputs").mkdir()
    (root / "observations").mkdir()
    cases, artifacts = [], []
    for fixture in fixtures:
        case_id = fixture["id"]
        if not re.fullmatch(r"[a-z0-9-]+", case_id):
            raise ValueError("fixture identity")
        path = root / "inputs" / (case_id + ".json")
        write_json(path, fixture)
        log = root / "observations" / (case_id + ".json")
        exit_code = command([str(executable), str(path)], root, env, log, 5)
        exit_path = root / "observations" / (case_id + "-exit.json")
        write_json(exit_path, {"id": case_id, "exitCode": exit_code,
                               "wallLimitSeconds": 5, "processGroupCleaned": True})
        observed = load_json(log)
        if observed["id"] != case_id or observed["expected"] != fixture["expected"]:
            raise ValueError("case observation binding")
        if observed["result"] not in ("pass", "fail") or exit_code != (0 if observed["result"] == "pass" else 1):
            raise ValueError("unexplained executable exit")
        details = observed["observation"]
        if observed["observed"].startswith("refuse:") and any(
                details[k] for k in ("allocatedOutput", "rendered", "trusted")):
            raise ValueError("refusal occurred after output/trust")
        cases.append({"id": case_id, "inputPath": path.relative_to(root).as_posix(),
                      "inputSHA256": digest(path), "expected": fixture["expected"],
                      "observed": observed["observed"], "result": observed["result"]})
        artifacts.extend([record(root, path), record(root, log), record(root, exit_path),
                          record(root, log.with_suffix(".command.json"))])
    return cases, artifacts


def proof_inventory(root):
    """Verify the complete receipt closure, including the independently red run."""
    main_path = regular(root, "receipt.json")
    receipt = load_json(main_path)
    validate(root, receipt)
    if receipt["status"] != "pass" or {c["id"] for c in receipt["cases"]} != REQUIRED:
        raise ValueError("incomplete main proof")
    checks = load_json(regular(root, "validator-checks.json"))
    if checks != [{"id": name, "result": "pass"} for name in (
            "unknown-version", "malformed", "missing-evidence", "empty-green-run",
            "false-upstream", "traversal", "absolute", "missing", "symlink",
            "tampered-hash", "tampered-input", "tampered-file-bytes", "duplicate-json-key")]:
        raise ValueError("incomplete validator proof")
    retention = load_json(regular(root, "repeat-retention.json"))
    if (retention.get("retention") != "pass" or retention.get("expectedNegativeControl") != "fail"
            or len(retention.get("priorReceiptHashes", [])) != 2):
        raise ValueError("incomplete repeat proof")
    files = {"receipt.json"}
    ids = [receipt["runID"]]
    for index, item in enumerate(retention["priorReceiptHashes"]):
        path = regular(root, item["path"])
        if digest(path) != item["sha256"] or path.name != "receipt.json":
            raise ValueError("changed sub-run receipt")
        sub = load_json(path)
        validate(path.parent, sub)
        prefix = "expected-failure-" if index == 0 else "repeat-"
        if (not path.parent.name.startswith(prefix) or sub["runID"] != path.parent.name
                or sub["code"] != receipt["code"]
                or sub["reviewedRevision"] != receipt["reviewedRevision"]):
            raise ValueError("sub-run identity/source binding")
        ids.append(sub["runID"])
        if index == 0:
            if (sub["status"] != "fail" or len(sub["cases"]) != 1
                    or sub["cases"][0]["id"] != "deliberate-failure-control"
                    or sub["cases"][0]["result"] != "fail"
                    or sub["cases"][0]["observed"] != "refuse:server-proof"
                    or load_json(regular(path.parent, "observations/deliberate-failure-control-exit.json"))["exitCode"] != 1):
                raise ValueError("negative control not preserved")
        elif sub["status"] != "pass" or {c["id"] for c in sub["cases"]} != REQUIRED:
            raise ValueError("incomplete repeat execution")
        files.add(item["path"])
        for field in ("code", "artifacts"):
            files.update((path.parent.relative_to(root) / x["path"]).as_posix() for x in sub[field])
        files.update((path.parent.relative_to(root) / c["inputPath"]).as_posix() for c in sub["cases"])
    if len(set(ids)) != 3 or retention.get("distinctRunIDs") != ids:
        raise ValueError("non-distinct run IDs")
    for field in ("code", "artifacts"):
        files.update(x["path"] for x in receipt[field])
    files.update(c["inputPath"] for c in receipt["cases"])
    if not {"validator-checks.json", "repeat-retention.json", "source-review.json"} <= files:
        raise ValueError("unbound proof artifact")
    return [record(root, regular(root, name)) for name in sorted(files)]


def retention_scratch():
    # Do not trust TMPDIR, HOME, an output argument, or a caller-supplied retention
    # destination. getconf reads the OS-assigned per-user Darwin scratch location.
    raw = subprocess.check_output(["/usr/bin/getconf", "DARWIN_USER_TEMP_DIR"],
                                  env={"PATH": "/usr/bin:/bin"}, text=True, timeout=5).strip()
    if not re.fullmatch(r"/(?:private/)?var/folders/[A-Za-z0-9_-]+/[A-Za-z0-9_-]+/T/", raw):
        raise ValueError("unexpected OS scratch root")
    scratch = Path("/private") / raw.lstrip("/") if raw.startswith("/var/") else Path(raw)
    scratch = scratch / "opencode"
    if (not scratch.is_dir() or any(p.is_symlink() for p in (scratch, *scratch.parents))
            or scratch.stat().st_uid != os.getuid()):
        raise ValueError("safe pre-existing opencode scratch required")
    return scratch


def retain_proof(invocation):
    inventory = proof_inventory(invocation)
    scratch = retention_scratch()
    if scratch == REPO or REPO in scratch.parents or invocation == scratch or invocation in scratch.parents:
        raise ValueError("retention must be outside disposable proof/worktree")
    bundle = Path(tempfile.mkdtemp(prefix="padded-protocol-proof-", dir=scratch))
    target = bundle / invocation.name
    target.mkdir(mode=0o700)
    try:
        # Copy only the validated evidence closure, never HOME, caches, arbitrary
        # output siblings or SwiftPM symlinks. Preserve every receipt-relative path
        # and byte, including nested build executable and all command metadata.
        for item in inventory:
            source = regular(invocation, item["path"])
            destination = target / item["path"]
            destination.parent.mkdir(parents=True, exist_ok=True)
            with source.open("rb") as incoming, destination.open("xb") as outgoing:
                shutil.copyfileobj(incoming, outgoing)
            destination.chmod(0o500 if os.access(source, os.X_OK) else 0o400)
        if proof_inventory(target) != inventory or proof_inventory(invocation) != inventory:
            raise ValueError("retained proof bytes changed")
        # A separate manifest binds the original invocation to the byte-identical
        # copy without changing receipt v1 or rewriting historical absolute argv.
        manifest = bundle / "retention.json"
        write_json(manifest, {"schemaVersion": 1, "status": "complete",
                              "sourceInvocation": str(invocation), "retainedInvocation": str(target),
                              "reviewedRevision": load_json(target / "receipt.json")["reviewedRevision"],
                              "files": inventory,
                              "excluded": "Unreferenced build intermediates, caches and temporary HOME only; no proof artifacts excluded."})
        if load_json(manifest)["files"] != proof_inventory(target):
            raise ValueError("retention manifest integrity")
        manifest.chmod(0o400)
        for directory in sorted((p for p in target.rglob("*") if p.is_dir()), reverse=True):
            directory.chmod(0o500)
        target.chmod(0o500)
        print("Retained proof manifest: " + str(manifest), flush=True)
        for item in load_json(target / "repeat-retention.json")["priorReceiptHashes"]:
            print(target / item["path"], flush=True)
        print(target / "receipt.json", flush=True)
    except BaseException:
        print("Incomplete retained proof (not acceptance evidence): " + str(bundle), file=sys.stderr, flush=True)
        raise


def main(output):
    if sys.version_info < (3, 9):
        raise ValueError("Python 3.9+ required")
    # Reject symlinks in every supplied output ancestor before mkdir/resolve.
    output = Path(os.path.abspath(output))
    for path in (output, *output.parents):
        if path.is_symlink():
            raise ValueError("symlink output")
    output.mkdir(parents=True, exist_ok=True)
    invocation = output / ("run-" + str(uuid.uuid4()))
    invocation.mkdir(mode=0o700)
    sources = source_paths()
    code = snapshot(invocation, sources)
    started = now()
    # Git is read only. Source snapshots/hashes identify an uncommitted task
    # patch as well as committed input; revision is never substituted for hashes.
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=REPO, text=True, timeout=5).strip()
    deps = [{"name": "Python", "version": sys.version.split()[0], "provenance": sys.executable},
            {"name": "model", "version": "1", "provenance": "original local Swift; no third-party packages"}]
    artifacts, cases = [], []
    receipt = {"schemaVersion": 1, "runID": invocation.name, "startedAt": started,
               "finishedAt": started, "reviewedRevision": revision, "codeKind": "local-model",
               "code": code, "artifacts": artifacts, "dependencies": deps, "cases": cases,
               "upstreamExecuted": False, "openBlockers": BLOCKERS, "status": "blocked"}
    try:
        # Audit the bounded executed Swift surface, not any upstream closure.
        allowed_imports = {"PackageDescription", "Foundation", "BoundedModel", "XCTest"}
        for item in code:
            source = invocation / item["path"]
            if source.suffix == ".swift":
                text = source.read_text()
                imports = set(re.findall(r"(?:@testable\s+)?import\s+(\w+)", text))
                if not imports <= allowed_imports or re.search(
                        r"URLSession|NWConnection|Socket|Process\(|dlopen|Keychain|SecItem|CGEvent", text):
                    raise ValueError("unexpected capability in executed Swift surface")
        audit = invocation / "source-review.json"
        write_json(audit, {"scope": "original local model and fixed standard-library harness",
                           "sourceFiles": code, "swiftImportAllowlist": sorted(allowed_imports),
                           "thirdPartyPackages": [], "upstreamExecuted": False,
                           "limits": {"inputBytes": 4096, "fixtureBytes": 32768, "outputBytes": 512,
                                      "dimension": 16, "caseSeconds": 5, "buildSeconds": 300,
                                      "jobs": 1},
                           "note": "Static capability check is bounded, not an OS sandbox or upstream audit."})
        artifacts.append(record(invocation, audit))
        env = {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "LANG": "en_US.UTF-8",
               "PYTHONDONTWRITEBYTECODE": "1"}
        for key, directory in (("HOME", "home"), ("TMPDIR", "tmp"),
                               ("CLANG_MODULE_CACHE_PATH", "clang-cache"),
                               ("SWIFTPM_MODULECACHE_OVERRIDE", "swift-cache"),
                               ("SWIFT_MODULE_CACHE_PATH", "swift-cache-frontend")):
            target = invocation / directory
            target.mkdir()
            env[key] = str(target)
        for name, args in (("swift-version", ["/usr/bin/xcrun", "swift", "--version"]),
                           ("sdk-version", ["/usr/bin/xcrun", "--sdk", "macosx", "--show-sdk-version"]),
                           ("sdk-path", ["/usr/bin/xcrun", "--sdk", "macosx", "--show-sdk-path"]),
                           ("bash-version", ["/bin/bash", "--version"]),
                           ("os-version", ["/usr/bin/sw_vers"])):
            log = invocation / (name + ".txt")
            result = command(args, invocation, env, log, 30)
            artifacts.append(record(invocation, log))
            artifacts.append(record(invocation, log.with_suffix(".command.json")))
            if result != 0:
                raise ValueError("installed tool/SDK not ready: " + name)
        deps.extend([
            {"name": "Swift/Foundation/XCTest/SwiftPM", "version": (invocation / "swift-version.txt").read_text().strip(),
             "provenance": "installed Apple toolchain; swift-version.txt"},
            {"name": "Apple macOS SDK", "version": (invocation / "sdk-version.txt").read_text().strip(),
             "provenance": "installed SDK; sdk-path.txt"},
            {"name": "bash", "version": (invocation / "bash-version.txt").read_text().splitlines()[0],
             "provenance": "/bin/bash; bash-version.txt"}])
        env["SDKROOT"] = (invocation / "sdk-path.txt").read_text().strip()
        if not Path(env["SDKROOT"]).is_dir():
            raise ValueError("installed SDK path unavailable")
        package = invocation / "code" / "ProtocolProof"
        options = ["--package-path", str(package), "--scratch-path", str(invocation / "build"),
                   "--cache-path", str(invocation / "package-cache"),
                   "--config-path", str(invocation / "package-config"),
                   "--security-path", str(invocation / "package-security"),
                   "--disable-sandbox", "--disable-automatic-resolution", "--jobs", "1",
                   "--build-system", "native"]
        for name, action in (("build", "build"), ("unit-tests", "test")):
            log = invocation / (name + ".txt")
            result = command(["/usr/bin/xcrun", "swift", action] + options, invocation, env, log, 300)
            artifacts.append(record(invocation, log))
            artifacts.append(record(invocation, log.with_suffix(".command.json")))
            if result != 0:
                raise ValueError(name + " failed")
        test_output = (invocation / "unit-tests.txt").read_text()
        for name in ("testEveryHeaderPrefixRefusesBeforeOutput", "testPolicyNeverConfersNativeTrust"):
            if not re.search(r"Test Case .*ModelTests " + name + r"\]' passed", test_output):
                raise ValueError("missing executed unit test: " + name)
        # Ask SwiftPM for its product directory: a same-named dSYM DWARF file
        # is debug data, not another executable and must never be selected.
        bin_log = invocation / "bin-path.txt"
        result = command(["/usr/bin/xcrun", "swift", "build"] + options + ["--show-bin-path"],
                         invocation, env, bin_log, 30)
        artifacts.extend([record(invocation, bin_log), record(invocation, bin_log.with_suffix(".command.json"))])
        if result != 0:
            raise ValueError("product directory query failed")
        bin_lines = [line for line in bin_log.read_text().splitlines() if line.startswith("/")]
        if len(bin_lines) != 1:
            raise ValueError("missing/ambiguous product directory")
        executable = (Path(bin_lines[0]) / "protocol-proof").resolve()
        regular(invocation, executable.relative_to(invocation).as_posix())
        artifacts.append(record(invocation, executable))
        fixtures = load_json(package / "Fixtures" / "cases.json")
        if not isinstance(fixtures, list) or {f["id"] for f in fixtures} != REQUIRED or len(fixtures) != len(REQUIRED):
            raise ValueError("missing/duplicate/unexpected security case")
        cases, case_artifacts = execute_cases(invocation, executable, fixtures, env)
        receipt["cases"] = cases
        artifacts.extend(case_artifacts)
        receipt["status"] = "pass" if all(c["result"] == "pass" for c in cases) else "fail"
        receipt["finishedAt"] = now()
        validate(invocation, receipt)
        if receipt["status"] != "pass":
            raise ValueError("security assertions failed")
        checks = adversarial_validation(invocation, receipt)
        check_path = invocation / "validator-checks.json"
        write_json(check_path, checks)
        artifacts.append(record(invocation, check_path))
        # Each sub-run has its OWN relative source, executable and tool inventory.
        # No earlier receipt or failed observation is ever rewritten.
        prior_receipts = []
        for name, negative in (("expected-failure", True), ("repeat", False)):
            sub = invocation / (name + "-" + str(uuid.uuid4()))
            sub.mkdir()
            # Reuse the audited frozen sources, not potentially changed live files.
            sub_code = []
            for item in code:
                target = sub / item["path"]
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(invocation / item["path"], target)
                sub_code.append(record(sub, target))
            if sub_code != code:
                raise ValueError("sub-run source snapshot changed")
            sub_artifacts = []
            for source in [executable] + [invocation / (x + ".txt") for x in
                                         ("swift-version", "sdk-version", "sdk-path", "bash-version", "os-version", "build", "unit-tests", "bin-path")]:
                target = sub / source.name
                shutil.copyfile(source, target)
                if source == executable:
                    target.chmod(0o700)
                sub_artifacts.append(record(sub, target))
                command_info = source.with_suffix(".command.json")
                if source.suffix == ".txt" and command_info.is_file():
                    copied = sub / command_info.name
                    shutil.copyfile(command_info, copied)
                    sub_artifacts.append(record(sub, copied))
            sub_fixtures = copy.deepcopy(fixtures)
            if negative:
                sub_fixtures = [copy.deepcopy(next(f for f in fixtures if f["id"] == "invalid-proof"))]
                sub_fixtures[0]["id"] = "deliberate-failure-control"
                sub_fixtures[0]["expected"] = "accept:symbolic-gates"
            sub_start = now()
            sub_cases, extra = execute_cases(sub, sub / "protocol-proof", sub_fixtures, env)
            sub_receipt = dict(receipt, runID=sub.name, startedAt=sub_start, finishedAt=now(),
                               code=sub_code, artifacts=sub_artifacts + extra, cases=sub_cases,
                               status="fail" if negative else "pass")
            validate(sub, sub_receipt)
            if negative and not (sub_cases[0]["result"] == "fail" and sub_cases[0]["observed"] == "refuse:server-proof"):
                raise ValueError("negative control did not fail as designed")
            if not negative and any(c["result"] != "pass" for c in sub_cases):
                raise ValueError("repeat security assertion failed")
            path = sub / "receipt.json"
            write_json(path, sub_receipt)
            prior_receipts.append((path, digest(path)))
            print(path, flush=True)
        if any(digest(p) != sha for p, sha in prior_receipts):
            raise ValueError("prior failure overwritten")
        retained = invocation / "repeat-retention.json"
        write_json(retained, {"distinctRunIDs": [receipt["runID"]] + [p.parent.name for p, _ in prior_receipts],
                             "priorReceiptHashes": [{"path": p.relative_to(invocation).as_posix(), "sha256": sha}
                                                     for p, sha in prior_receipts],
                             "expectedNegativeControl": "fail", "retention": "pass"})
        artifacts.append(record(invocation, retained))
        for p, _ in prior_receipts:
            artifacts.append(record(invocation, p))
        receipt["finishedAt"] = now()
        validate(invocation, receipt)
    except BaseException as error:
        # Keep partial evidence and explicitly non-green receipt, even on interruption.
        receipt["status"] = "fail" if any(c["result"] == "fail" for c in receipt["cases"]) else "blocked"
        failure = invocation / "failure.json"
        write_json(failure, {"errorType": type(error).__name__, "reason": str(error),
                             "stage": "local proof incomplete"})
        known = {item["path"] for item in artifacts}
        for partial in sorted(invocation.glob("*.txt")):
            if partial.relative_to(invocation).as_posix() not in known:
                artifacts.append(record(invocation, partial))
        for partial in sorted(invocation.glob("*.command.json")):
            if partial.relative_to(invocation).as_posix() not in known:
                artifacts.append(record(invocation, partial))
        artifacts.append(record(invocation, failure))
        receipt["finishedAt"] = now()
        write_json(invocation / "receipt.json", receipt)
        print(invocation / "receipt.json", flush=True)
        return 1
    write_json(invocation / "receipt.json", receipt)
    print(invocation / "receipt.json", flush=True)
    # Exit zero only after the full three-run proof survives independently of the
    # disposable worktree. Failed/incomplete copies never replace original output.
    try:
        retain_proof(invocation)
    except BaseException as error:
        print("Proof retention failed: " + str(error), file=sys.stderr, flush=True)
        return 1
    return 0


if __name__ == "__main__":
    def interrupted(signum, frame):
        raise InterruptedError("proof interrupted by signal " + str(signum))
    signal.signal(signal.SIGTERM, interrupted)
    signal.signal(signal.SIGINT, interrupted)
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", required=True)
    args = parser.parse_args()
    sys.exit(main(args.output))
