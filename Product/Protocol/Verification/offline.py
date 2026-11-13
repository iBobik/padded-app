#!/usr/bin/env python3
"""Exact offline Swift package verification. No downloads or live peers.

All generated files, including copied mutated sources, remain in a fresh
retained external scratch root. A nonzero exit never produces a pass receipt.
"""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile


CASES = (
    "ValidWireAndPixels", "EncoderBytes", "EveryFragmentBoundary",
    "EveryTruncatedPrefixEOF", "DimensionsAndArithmetic", "PixelProfileEveryField",
    "NamesAndFailureReasons", "SecurityAllowlistAndVersion",
    "UnsupportedEncodingBeforeBody", "AncillaryMessagesRefusedAtType",
    "RectangleGeometryAndCounts", "UpdateByteBudgetBeforeBody", "InputBudget",
    "TimeoutsAndClock", "DemandAndQueueExhaustion", "WrongPhaseDuplicateAndTrailing",
    "ResetAndImmutableFrames", "PartialRectanglesPreserveFrame",
    "AuthenticatedStreamCallerPrecondition", "RetainedFixtureIdentity",
)
BASE = Path(__file__).resolve().parents[1]
APPROVED = Path("/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode")
ROOT = Path(tempfile.mkdtemp(prefix="rfb-offline-", dir=APPROVED))
REPORT = {"status": "incomplete", "scratch": str(ROOT), "runs": [],
          "scope": "RestrictedRFB package, synthetic fixtures, compiler/test commands and retained outputs only",
          "not_proven": "live interoperability, authentication/crypto/peer/account authority, whole-OS absence"}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def inventory(root):
    return {str(p.relative_to(root)): digest(p) for p in sorted(root.rglob("*")) if p.is_file()}


def run(command, cwd, env, output, timeout):
    result = subprocess.run(command, cwd=cwd, env=env, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=timeout, check=False)
    output.write_bytes(result.stdout)
    return result.returncode, result.stdout.decode("utf-8", errors="replace")


def verify():
    swift = shutil.which("swift")
    if not swift:
        raise RuntimeError("installed Swift unavailable; no installation attempted")
    swift = str(Path(swift).resolve())
    # Never consult ambient package repositories, credentials or personal caches.
    env = {"PATH": os.path.dirname(swift) + ":/usr/bin:/bin:/usr/sbin:/sbin",
           "HOME": str(ROOT / "home"), "CFFIXED_USER_HOME": str(ROOT / "home"),
           "TMPDIR": str(ROOT / "tmp"), "XDG_CACHE_HOME": str(ROOT / "cache"),
           "CLANG_MODULE_CACHE_PATH": str(ROOT / "clang-cache"),
           "SWIFTPM_MODULECACHE_OVERRIDE": str(ROOT / "swift-cache"),
           "LC_ALL": "C", "GIT_TERMINAL_PROMPT": "0"}
    for key in ["HOME", "TMPDIR", "XDG_CACHE_HOME", "CLANG_MODULE_CACHE_PATH", "SWIFTPM_MODULECACHE_OVERRIDE"]:
        Path(env[key]).mkdir(parents=True, exist_ok=True)
    # On macOS /usr/bin/swift is a tool-selection shim, not the compiler.
    # Resolve installed tools without downloads or license acceptance and retain
    # exact compiler/frontend identities as well as the selection output.
    REPORT["compiler_tools"] = {}
    if sys.platform == "darwin":
        for tool in ["swift", "swiftc", "swift-frontend"]:
            status, path = run(["/usr/bin/xcrun", "--no-cache", "--find", tool], ROOT,
                               env, ROOT / (tool + "-selection.txt"), 30)
            selected = Path(path.strip())
            if status or not selected.is_file():
                raise RuntimeError("installed tool unavailable: " + tool)
            REPORT["compiler_tools"][tool] = {"path": str(selected), "sha256": digest(selected)}
            if tool == "swift":
                swift = str(selected)
                env["PATH"] = str(selected.parent) + ":/usr/bin:/bin:/usr/sbin:/sbin"
    code, text = run([swift, "--version"], ROOT, env, ROOT / "tool.txt", 30)
    if code:
        raise RuntimeError("installed Swift readiness failed; no install/license acceptance attempted")
    REPORT["tool"] = {"path": swift, "sha256": digest(Path(swift)), "version": text.strip()}
    source_paths = [BASE / "Package.swift", BASE / "README.md", Path(__file__).resolve()]
    for folder in ["Sources", "Tests", "Fixtures"]:
        source_paths += sorted(p for p in (BASE / folder).rglob("*") if p.is_file())
    REPORT["sources"] = {str(p.relative_to(BASE)): digest(p) for p in source_paths}
    REPORT["input_sha256"] = digest(BASE / "Fixtures/raw.hex")
    # This exact manifest is dependency-free. No resolver/network work is needed.
    manifest = (BASE / "Package.swift").read_text()
    if ".package(" in manifest or "binaryTarget" in manifest or "plugins:" in manifest:
        raise RuntimeError("unexpected external build dependency or plugin")
    tests = (BASE / "Tests/RestrictedRFBTests/RestrictedRFBTests.swift").read_text()
    found = re.findall(r"func test(\w+)\(\) throws", tests)
    if sorted(found) != sorted(CASES):
        raise RuntimeError("exact required case inventory changed")
    forbidden = r"\b(?:URLSession|NWConnection|NWListener|socket|connect|listen|getaddrinfo|SecItemCopyMatching|Process|Virtualization|dlopen)\s*\("
    for source in (BASE / "Sources").rglob("*.swift"):
        if re.search(forbidden, source.read_text()):
            raise RuntimeError("unexpected effect API in declared module")
    mutations = [
        ("baseline", None, None, None, None),
        ("encoding", "guard encoding == 0 else { throw RFBError.encoding } // MUTATION_ENCODING",
         "guard encoding == 0 || encoding == 1 else { throw RFBError.encoding } // MUTATION_ENCODING",
         "testUnsupportedEncodingBeforeBody", "ENCODING_ASSERTION"),
        ("bounds", "width <= RFBLimits.dimension,\n          height <= RFBLimits.dimension",
         "width <= 65535,\n          height <= 65535",
         "testDimensionsAndArithmetic", "BOUNDS_ASSERTION"),
        ("pixel", "framebuffer[dst] = input[src] // MUTATION_PIXEL",
         "framebuffer[dst] = input[src] ^ 1 // MUTATION_PIXEL",
         "testValidWireAndPixels", "PIXEL_ASSERTION"),
    ]
    for name, old, new, intended_case, assertion in mutations:
        directory = ROOT / name
        package = directory / "package"
        package.mkdir(parents=True)
        for relative in REPORT["sources"]:
            if relative.startswith("Verification/") or relative == "README.md":
                continue
            target = package / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(BASE / relative, target)
        implementation = package / "Sources/RestrictedRFB/RestrictedRFB.swift"
        if old:
            content = implementation.read_text()
            if content.count(old) != 1:
                raise RuntimeError("compiled mutation anchor missing/nonunique: " + name)
            implementation.write_text(content.replace(old, new))
        case_env = dict(env, RFB_FIXTURES=str(package / "Fixtures"))
        command = [swift, "test", "--package-path", str(package),
                   "--scratch-path", str(directory / "build"),
                   "--cache-path", str(directory / "cache"),
                   "--config-path", str(directory / "config"),
                   "--security-path", str(directory / "security"),
                   "--disable-sandbox", "--disable-automatic-resolution",
                   "--skip-update", "-c", "release", "--jobs", "2"]
        output = directory / "output.txt"
        status, text = run(command, ROOT, case_env, output, 300)
        executables = sorted((directory / "build").rglob("*.xctest/Contents/MacOS/*"))
        if not executables:  # Linux SwiftPM is also usable, without a bundle.
            executables = sorted(p for p in (directory / "build").rglob("*.xctest") if p.is_file())
        record = {"variant": name, "command": command, "exit": status,
                  "code_inputs": inventory(package), "output_sha256": digest(output),
                  "executables": {str(p.relative_to(ROOT)): digest(p) for p in executables if p.is_file()}}
        REPORT["runs"].append(record)
        if not record["executables"] or "Build complete!" not in text:
            raise RuntimeError(name + " did not compile an actual test executable: " + str(output))
        for case in CASES:
            if not re.search(r"Test Case .*test" + case + r".* (?:passed|failed) \(", text):
                raise RuntimeError(name + " missing executed case " + case + ": " + str(output))
        if re.search(r"(?:[1-9]\d* (?:test\w* )?skipped|Test Case .* skipped)", text, re.I):
            raise RuntimeError("skipped test in " + name)
        counts = re.findall(r"Executed (\d+) tests?, with (\d+) failures?", text)
        if not counts or any(int(n) != len(CASES) for n, _ in counts):
            raise RuntimeError("unexpected exact test count in " + name)
        # Loop inventories are required as well as XCTest family presence.
        if ("RFB_CASE fragmentation=69" not in text or "RFB_CASE truncated=112" not in text
                or "RFB_CASE malformedEncodingSplits=17" not in text):
            raise RuntimeError("missing exact fragmented/truncated loop counts: " + str(output))
        if name == "baseline":
            if status != 0 or any(int(f) != 0 for _, f in counts):
                raise RuntimeError("baseline failed: " + str(output))
        else:
            if status == 0 or assertion not in text or not re.search(
                    r"Test Case .*" + intended_case + r".* failed \(", text):
                raise RuntimeError("mutation did not fail intended assertion: " + str(output))
            record["intended_assertion"] = assertion
        record["executed_cases"] = list(CASES)
        record["case_count"] = len(CASES)
        record["skips"] = 0
        record["build_products"] = {
            str(p.relative_to(ROOT)): digest(p) for p in sorted((directory / "build").rglob("*"))
            if p.is_file() and (p.suffix in [".o", ".swiftmodule", ".swiftdoc", ".yaml"]
                                or p.name == "description.json")}
        if sys.platform == "darwin":
            for executable in executables:
                link_output = directory / (executable.name + "-linked.txt")
                status, _ = run(["/usr/bin/otool", "-L", str(executable)], ROOT, case_env, link_output, 30)
                if status:
                    raise RuntimeError("cannot inventory linked executable")
                record["linked_output_sha256"] = digest(link_output)
        print(name + ": executed " + str(len(CASES)) + " cases; " +
              ("pass" if name == "baseline" else "intended assertion failed"), flush=True)
    if REPORT["sources"] != {str(p.relative_to(BASE)): digest(p) for p in source_paths}:
        raise RuntimeError("source changed during verification; no coherent pass receipt")
    REPORT["status"] = "pass"
    REPORT["effect_inventory"] = {
        "module": "Foundation Data, owned bytes and injected UInt64 time only",
        "commands": "installed xcrun tool selection, swift --version, four dependency-free swift test builds and otool linked inventories",
        "outputs": "fresh external scratch only; source/test/fixture copies, caches, binaries, logs, receipt",
        "network_listeners_dns_credentials_accounts_vm_services_acl_keychain_install": "no calls in declared module/command inventory",
        "signing": "no signing command requested"}


try:
    verify()
except Exception as error:
    REPORT["status"] = "fail"
    REPORT["error"] = str(error)
finally:
    (ROOT / "receipt.json").write_text(json.dumps(REPORT, indent=2, sort_keys=True) + "\n")
    print("receipt: " + str(ROOT / "receipt.json"), flush=True)
if REPORT["status"] != "pass":
    print(REPORT.get("error", "verification incomplete"), file=sys.stderr)
    sys.exit(1)
