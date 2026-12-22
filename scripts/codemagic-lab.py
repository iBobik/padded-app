#!/usr/bin/env python3
"""Local control for a disposable Codemagic lab. Never send the API token to the VM."""
import argparse
import getpass
import ipaddress
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
BUNDLE = ROOT / ".build" / ("padded-display-lab.tar" if os.environ.get("PADDED_DISPLAY_LAB") == "1"
                            else "padded-lab.tar")


def prepare():
    # Local Xcode can be newer than the macOS image on the builder.
    os.environ["MACOSX_DEPLOYMENT_TARGET"] = "27.0"
    os.environ["PADDED_CODEMAGIC_BUILD"] = "1"
    subprocess.run(["bash", "scripts/build-padded.sh", "--adhoc"], check=True)
    subprocess.run(["bash", "scripts/build-padded-session-check.sh", "--codemagic"], check=True)
    tmp = BUNDLE.with_suffix(".tmp")
    subprocess.run(["tar", "-cf", tmp, "scripts/check-padded-codemagic.sh",
                    "Tests/PaddedVM/run.sh", ".build/padded-adhoc/Padded.app",
                    ".build/padded-adhoc/SessionCheck"],
                   env=dict(os.environ, COPYFILE_DISABLE="1"), check=True)
    tmp.replace(BUNDLE)
    print(BUNDLE)


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


class NotReady(SystemExit):
    """Codemagic has not assigned an SSH endpoint yet."""


def api(path, body=None):
    token = subprocess.check_output(["security", "find-generic-password", "-a", getpass.getuser(),
                                     "-s", "padded-codemagic-api", "-w"], text=True).strip()
    request = urllib.request.Request(
        "https://codemagic.io/api/v3/" + path,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"x-auth-token": token, "Content-Type": "application/json"})
    try:
        with urllib.request.build_opener(NoRedirect).open(request, timeout=30) as reply:
            if reply.status == 204:
                return None
            result = json.load(reply)
            if reply.status == 202 and "data" not in result:
                raise NotReady("Remote access is not ready yet (HTTP 202)")
            return result["data"]
    except urllib.error.HTTPError as error:
        raise SystemExit(f"Codemagic HTTP {error.code}: {error.reason}") from None


def identifier(value):
    if not re.fullmatch(r"[a-zA-Z0-9_-]+", value):
        raise argparse.ArgumentTypeError("Invalid ID")
    return value


def ssh_credentials(script):
    # Parse only the two fields we need, never execute provider shell code.
    key = re.search(r"-----BEGIN ([A-Z0-9]+ )?PRIVATE KEY-----\n[A-Za-z0-9+/=\n]+"
                    r"-----END (?:[A-Z0-9]+ )?PRIVATE KEY-----", script)
    endpoint = re.search(r" -p (\d{1,5}) builder@([\d.]+)\s", script)
    if not key or not endpoint or not 1 <= int(endpoint[1]) <= 65535:
        raise SystemExit("Unrecognized Codemagic SSH script")
    host = ipaddress.IPv4Address(endpoint[2])
    if not host.is_global:
        raise SystemExit("Expected a public Codemagic gateway")
    return key[0] + "\n", str(host), endpoint[1]


def send(build_id):
    # The API can advertise a script before the SSH gateway serves it.
    # Refresh the URL, never repeat a transfer or start another VM.
    for attempt in range(4):
        url = api(f"builds/{build_id}/remote-access")["ssh"]["script_url"]
        if urllib.parse.urlsplit(url)[:2] != ("https", "api.codemagic.io"):
            raise SystemExit("Unexpected SSH script origin")
        try:
            with urllib.request.build_opener(NoRedirect).open(url, timeout=15) as response:
                key, host, port = ssh_credentials(response.read(65536).decode())
            break
        except (urllib.error.URLError, TimeoutError):
            if attempt == 3:
                raise SystemExit("Could not retrieve temporary SSH credentials") from None
            time.sleep(4)
    dest = f"padded-{build_id}.tar"
    with tempfile.TemporaryDirectory() as directory, BUNDLE.open("rb") as bundle:
        identity = Path(directory) / "key"
        identity.touch(mode=0o600)
        identity.write_text(key)
        subprocess.run(["ssh", "-T", "-F", "/dev/null", "-o", "BatchMode=yes",
                        "-o", "IdentitiesOnly=yes", "-o", "ConnectTimeout=10",
                        "-o", "StrictHostKeyChecking=accept-new",
                        "-o", f"UserKnownHostsFile={directory}/known_hosts",
                        "-i", identity, "-p", port, "builder@" + host,
                        f'umask 077; cd "$HOME" && cat > {dest}.part && mv {dest}.part {dest}'],
                       stdin=bundle, check=True, timeout=90)


def start(app_id, branch):
    return identifier(api(f"apps/{app_id}/builds", {
        "workflow_id": "padded-session", "branch": branch,
        "ssh_access_enabled": True, "instance_type": "mac_mini_m2"})["id"])


TERMINAL = {"finished", "failed", "canceled", "timeout", "skipped"}


def run_lab(app_id, branch):
    prepare()
    build = start(app_id, branch)
    base = f"builds/{build}"
    print(f"Codemagic: {build}", flush=True)
    try:
        deadline = time.monotonic() + 600
        while True:
            try:
                send(build)
                break
            except NotReady:
                status = api(base)["status"]
                if status in TERMINAL or time.monotonic() >= deadline:
                    raise SystemExit(f"No SSH access: {status}")
                time.sleep(6)
        print("Bundle sent; waiting for session check", flush=True)
        deadline = time.monotonic() + 465
        while time.monotonic() < deadline:
            step = next((a for a in api(base + "/actions") if a["type"] == "script"), None)
            if step and step["status"]:
                log = api(f"{base}/actions/{step['id']}/log")
                if log["text"]:
                    text = log["text"]
                    path = BUNDLE.parent / f"padded-session-{build}.log"
                    path.write_text(text)
                    print(text, flush=True)
                    if step["status"] != "success" or not re.search(
                            r"^PASS: Codemagic A/B session check", text, re.M):
                        raise SystemExit(f"Session check failed: {path}")
                    return
            if api(base)["status"] in TERMINAL:
                raise SystemExit("Build ended without a session check log")
            time.sleep(4)
        raise SystemExit("Session check timed out")
    finally:
        # A debug build can keep the VM allocated after the test has ended.
        if api(base)["status"] not in TERMINAL:
            try:
                api(base + "/cancel", {})
            except NotReady:
                # HTTP 202 can acknowledge cancellation before the VM stops.
                pass
        print(f"Codemagic: {api(base)['status']}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("prepare")
    for action in ("start", "run"):
        command = commands.add_parser(action)
        command.add_argument("app_id", type=identifier)
        command.add_argument("--branch", default="main")
    for action in ("status", "send", "log", "cancel"):
        command = commands.add_parser(action)
        command.add_argument("build_id", type=identifier)
    args = parser.parse_args()
    os.chdir(ROOT)
    if args.action == "prepare":
        prepare()
    elif args.action == "run":
        run_lab(args.app_id, args.branch)
    elif args.action == "start":
        if not BUNDLE.is_file():
            parser.error("Run prepare before starting a VM")
        print(start(args.app_id, args.branch))
    elif args.action == "status":
        print(api(f"builds/{args.build_id}")["status"])
    elif args.action == "send":
        send(args.build_id)
    elif args.action == "log":
        actions = f"builds/{args.build_id}/actions"
        for action in api(actions):
            if action["type"] == "script":
                log = api(f"{actions}/{action['id']}/log")
                print(log["text"] or log["state"])
    elif args.action == "cancel":
        api(f"builds/{args.build_id}/cancel", {})


if __name__ == "__main__":
    main()
