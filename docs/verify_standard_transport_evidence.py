"""Check documentary coverage and traceability without accessing cited sources."""

import copy
import json
import math
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit


CLAIMS = set("""
releaseIdentity ownerReportedOffer standardSelection appleImplementationRevision
keyPresentation pinOrdering responseExposure currentM2 candidateRevision
candidateBackend directDependencies transitiveClosure projectLicense
authenticatedControl authenticatedSelection authenticatedFrames authenticatedInput
geometry work alternateGrant accountSession sessionDisplay frameSource focusedKey
pointerDestination rebind logout detach agentReplacement queuedFrames queuedInput
reconnect
""".split())


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def text(value):
    return isinstance(value, str) and bool(value.strip())


def validate(report):
    require(report["t007Disposition"] == "held", "T007 hold")
    require(report["gate"] == "Stop before T007 dispatch or Verify for independent "
            "technical review. No U5, SC6, T012 or T008 release.", "downstream hold")
    for key in ("scope", "priorCoverage", "stopReason"):
        require(text(report[key]), key)

    attempts = report["attempts"]
    budget = report["budget"]
    require(isinstance(attempts, list), "attempt ledger")
    require(type(budget["requests"]) is int and
            budget["requests"] == len(attempts) <= 8, "request budget")
    minutes = budget["elapsedMinutes"]
    require(type(minutes) in (int, float) and math.isfinite(minutes)
            and 0 <= minutes <= 45, "time budget")
    revisions = set()
    for attempt in attempts:
        url = urlsplit(attempt["url"])
        require(url.scheme == "https" and url.hostname, "attempt URL")
        require(text(attempt["result"]) and text(attempt["novelty"]), "attempt detail")
        revision = attempt["revision"]
        if revision is not None:
            require(re.fullmatch(r"[0-9a-f]{40}", revision), "revision")
            revisions.add(revision)
    require(type(budget["candidates"]) is int and
            budget["candidates"] == len(revisions) <= 2, "candidate budget")

    sources = report["sources"]
    require(isinstance(sources, dict), "source catalog")
    for source in sources.values():
        for key in ("publisher", "document", "url", "locator", "fact", "scope"):
            require(text(source[key]), f"source {key}")
        url = urlsplit(source["url"])
        require((url.scheme == "https" and url.hostname and url.path) or
                (url.scheme == "file" and url.path.startswith("/")), "citation URL")

    claims = report["claims"]
    require(set(claims) == CLAIMS, "claim checklist")
    for claim in claims.values():
        require(set(claim) <= {"support", "contrary", "context", "unknown", "finding"},
                "unrecognized conclusion")
        for field in ("support", "contrary", "context"):
            references = claim.get(field, []) if field == "context" else claim[field]
            require(isinstance(references, list), "citation list")
            require(all(text(ref) and ref in sources for ref in references), "citation reference")
        gaps = claim["unknown"]
        require(isinstance(gaps, list) and all(text(gap) for gap in gaps), "unknown field")
        require(claim["support"] or gaps, "missing evidence or gap")
        expected = "supported" if claim["support"] else "unknown"
        require(claim.get("finding", expected) == expected, "unsupported conclusion")


def negative_controls(report):
    cases = [
        ("claim checklist", lambda r: r["claims"].pop("logout")),
        ("citation reference", lambda r: r["claims"]["logout"]["contrary"].append(None)),
        ("unsupported conclusion", lambda r: r["claims"]["logout"].update(
            support=[], finding="supported", unknown=["Unverified."])),
        ("time budget", lambda r: r["budget"].update(elapsedMinutes=46)),
        ("T007 hold", lambda r: r.update(t007Disposition="released")),
    ]
    for reason, change in cases:
        altered = copy.deepcopy(report)
        change(altered)
        try:
            validate(altered)
        except ValueError as error:
            if str(error) == reason:
                continue
            raise
        raise ValueError(f"negative control accepted: {reason}")


if __name__ == "__main__":
    try:
        with Path(sys.argv[1]).open(encoding="utf-8") as stream:
            report = json.load(stream)
        validate(report)
        negative_controls(report)
    except (KeyError, TypeError, ValueError, OSError, IndexError) as error:
        sys.exit(f"FAIL: {error}")
    print(f"PASS: {len(CLAIMS)} claims; 5 negative controls; T007 held (documentary check only)")
