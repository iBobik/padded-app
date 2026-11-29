"""Exercise real window controls against independently specified fixture outcomes."""
import json
import subprocess
import sys
from pathlib import Path


C, F, I = "confirmed", "failed", "indeterminate"
READY = ("start", "stop")
JUDGE = ("match", "wrong", "unclear", "stop")
AUTHORIZE = ("key", "stop")
SCOPE = "Synthetic passage • same Mac • A and B • direct Standard TCP 127.0.0.1:5900 (modeled)"
PREFIX = ["setup", "baseline", "C10", "open", "C14"]
GRANTED = ["M1", "M2", "login", "request separate B", "grant", "protected separate B"]
cases = []
PREPARED = dict(setupAvailable=True, preflight="fresh-positive", hostKey="fixture fingerprint",
                pinState="empty", enrollment="protected-atomic", m2="current-valid",
                grant="current-protected-separate-B", fieldA=False, fieldB=True)


def state(trace=(), verdicts=(I, I, I), reason="Awaiting start", controls=READY,
          *, visible=True):
    return (list(trace), verdicts, reason, controls, visible)


def add(name, fixture, steps):
    # Press every control again after termination. The finished window must
    # preserve its report and must never restart, reauthorize, or send again.
    steps += [(action, steps[-1][1]) for action in ("key", "start", "match", "key", "stop")]
    cases.append((name, {**PREPARED, **fixture}, steps))


def refusal(fault, observed, **fixture):
    connected = "open" in observed
    final = state(observed + (["disconnect"] if connected else []),
                  (I, I, C if connected else I), fault, ())
    add(fault, fixture, [("key", state()), ("start", final)])


refusal("setup-unavailable", ["setup"], setupAvailable=False)
for fault in ("c10-negative", "c10-missing", "c10-stale"):
    refusal(fault, PREFIX[:3], preflight=None if fault == "c10-missing" else fault)
refusal("key-missing", PREFIX, hostKey=None)
refusal("key-invalid", PREFIX, hostKey="malformed")
for fault in ("mismatch", "corrupt", "unreadable"):
    refusal(fault, PREFIX, pinState=fault)
for fault in ("commit-failed", "unprotected-pin", "conflicting-enrollment"):
    refusal(fault, PREFIX, enrollment=fault)
for fault in ("m2-missing", "m2-invalid", "m2-stale"):
    refusal(fault, PREFIX + ["enrolled"] + GRANTED[:2], m2=None if fault == "m2-missing" else fault)
for fault in ("grant-missing", "grant-stale", "grant-unprotected", "grant-denied",
              "grant-ambiguous", "grant-console"):
    refusal(fault, PREFIX + ["enrolled"] + GRANTED[:5], grant=None if fault == "grant-missing" else fault)


def passage(name, fixture=None, *, judgement="match", image=C, delivery=C,
            continuity=C, send=True, close=False):
    fixture = fixture or {}
    pin_event = "matched" if fixture.get("pinState") == "matching" else "enrolled"
    trace = PREFIX + [pin_event] + GRANTED
    if fixture.get("scene") == "missing":
        add(name, fixture, [("start", state(trace + ["disconnect"], (I, I, continuity),
                                            "frame-missing", ()))])
        return
    trace += ["first frame"]
    displayed = state(trace, reason="Compare first frame with independent reference", controls=JUDGE)
    steps = [("start", displayed), ("key", displayed)]
    if close:
        steps.append(("close", state(trace + ["disconnect"], (I, I, continuity), "window-closed",
                                     (), visible=False)))
    else:
        trace = trace + ["judgement"]
        if image != C:
            why = "wrong-image" if image == F else "image-indeterminate"
            steps.append((judgement, state(trace + ["disconnect"], (image, I, continuity), why, ())))
        else:
            authorized = state(trace, (C, I, I), "Awaiting separate authorization for one modeled key",
                               AUTHORIZE)
            steps.append((judgement, authorized))
            if send:
                trace = trace + ["one key"]
                if fixture.get("echo"):
                    trace.append("stream echo")
                trace.append("field monitors")
            steps.append(("key" if send else "stop",
                          state(trace + ["disconnect"], (C, delivery if send else I, continuity),
                                "observation-complete" if send else "operator-stop", ())))
    add(name, fixture, steps)


passage("first-use")
passage("stored-match", {"pinState": "matching"})
passage("withhold", send=False)
passage("close", close=True)
passage("operator-rejects", judgement="wrong", image=F)
passage("operator-unsure", judgement="unclear", image=I)
for scene, verdict in (("a", F), ("mixed", F), ("wrong-content", F), ("unclear", I), ("missing", I)):
    passage(scene, {"scene": scene}, image=verdict)
for name, a, b, expected in [
    ("wrong-recipient", True, False, F), ("both-receive", True, True, F),
    ("neither-receives", False, False, F), ("no-A-monitor", None, True, I),
    ("no-B-monitor", False, None, I), ("echo-only", None, None, I),
]:
    passage(name, {"fieldA": a, "fieldB": b, "echo": name == "echo-only"}, delivery=expected)
for timeline, expected in (("logout", F), ("replacement", F), ("gap", I),
                           ("no-baseline", I), ("no-end", I), ("names-only", I)):
    passage(timeline, {"timeline": timeline}, continuity=expected)


def require(ok, name, field):
    if not ok:
        raise SystemExit(f"{name}: incorrect {field}")


def check(name, fixture, observed, expected):
    trace, verdicts, reason, controls, visible = expected
    frame = "first frame" in trace and "disconnect" not in trace
    store = fixture["pinState"]
    pin = "absent"
    if "enrolled" in trace or store == "matching":
        pin = "fixture fingerprint"
    elif store in ("corrupt", "unreadable", "mismatch"):
        pin = "existing other value"
    elif fixture["enrollment"] == "conflicting-enrollment" and "C14" in trace:
        pin = "competing winner"
    image, receipt, original = verdicts
    report = (f"B image: {image}   •   B input delivery: {receipt}   •   Original A continuity: {original}"
              f"\nState: {reason}\n" + ("Success for this synthetic passage only" if verdicts == (C, C, C)
                                        else "No confirmed passage"))
    fields = {
        "visible": visible, "reference": True, "scope": SCOPE, "trace": trace,
        "gateView": "Modeled gates: " + (" → ".join(trace) or "not started"),
        "enabled": sorted(controls), "result": report, "frame": frame, "disposed": not frame,
        "caption": "Experiment — plocha neověřena" if frame else "",
        "keys": int("one key" in trace), "plain": True,
        "writes": int("enrolled" in trace), "pin": pin,
    }
    for field, value in fields.items():
        require(observed[field] == value, name, field)


def main():
    requests = [{"fixture": None if name == "first-use" else fixture,
                 "actions": [action for action, _ in steps]} for name, fixture, steps in cases]
    require(len(cases) == len({name for name, _, _ in cases}) == 44, "inventory", "case count")
    output = subprocess.run([sys.executable, "-B", str(Path(__file__).with_name("run.py")),
                             "--exercise-controls"], input=json.dumps(requests), text=True,
                            stdout=subprocess.PIPE, check=True, timeout=180)
    reports = json.loads(output.stdout)
    require(len(reports) == len(cases), "walkthrough", "report count")
    checked = 0
    for (name, fixture, steps), snapshots in zip(cases, reports):
        expected = [state()] + [after for _, after in steps]
        require(len(snapshots) == len(expected), name, "observation count")
        for snapshot, after in zip(snapshots, expected):
            check(name, fixture, snapshot, after)
            checked += 1
        print(f"{name}: {'/'.join(expected[-1][1])}; {expected[-1][2]}")
    print(f"{len(cases)} fixture passages; {checked} checked window states")


if __name__ == "__main__":
    main()
