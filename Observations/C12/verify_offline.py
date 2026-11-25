"""Run the reviewed adapter with a scripted socket and clock, in process."""

import contextlib
import io
from pathlib import Path
import socket
import sys
from unittest.mock import patch


class Violation(BaseException):
    pass


blocked = []


def guard(event, args):
    if (event.startswith(("socket.", "subprocess.", "os.exec", "os.spawn",
                          "os.posix_spawn", "os.fork", "pty.spawn"))
            or event == "os.system"):
        blocked.append(event)
        raise Violation


def check(condition):
    if not condition:
        raise AssertionError


def exercise(attempt, chunks, result, connect=None):
    # Exact operation script: no unlisted reads, retries, writes or cleanup.
    now = 100.0
    events = []
    sizes = []
    budgets = []

    def step(item):
        nonlocal now
        delay, value = item
        now += delay
        if isinstance(value, BaseException):
            raise value
        return value

    class Peer:
        def __enter__(self):
            return self

        def __exit__(self, *exc):
            events.append("close")

        def settimeout(self, budget):
            events.append("budget")
            budgets.append((budget, 105 - now))

        def connect(self, endpoint):
            events.append("connect")
            check(endpoint == ("127.0.0.1", 5900))
            step(connect or (0.25, None))

        def recv(self, size):
            events.append("read")
            index = len(sizes)
            sizes.append(size)
            check(index < len(chunks))
            data = step(chunks[index])
            check(len(data) <= size)
            return data

    def factory(*args):
        events.append("open")
        check(args == (socket.AF_INET, socket.SOCK_STREAM, socket.IPPROTO_TCP))
        return Peer()

    with patch.object(socket, "socket", factory):
        check(attempt(lambda: now) == result)
    check(events == ["open", "budget", "connect"] + ["budget", "read"] * len(chunks)
          + ["close"])
    left = 12
    for size, (_, value) in zip(sizes, chunks):
        check(size == left)
        if isinstance(value, bytes):
            left -= len(value)
    check(all(0 < actual == expected <= 5 for actual, expected in budgets))


def verify():
    source = Path(__file__).with_name("greeting.py").read_text()

    def load(text):
        namespace = {"__name__": "offline_reader"}
        exec(compile(text, "greeting.py", "exec"), namespace)
        return namespace

    module = load(source)
    main = module["main"]
    for args in ([], ["--manual-once", "other"], ["unknown"]):
        check(main(args) == "refused")
    with patch.object(sys.stdin, "isatty", return_value=False):
        check(main(["--manual-once"]) == "refused")
    with patch.object(sys.stdin, "isatty", return_value=True):
        for reply, expected in [("no", "refused"), (EOFError(), "refused"),
                                (KeyboardInterrupt(), "cancelled")]:
            with patch("builtins.input", side_effect=[reply]):
                check(main(["--manual-once"]) == expected)
        with patch("builtins.input", return_value="C12 consent reviewed"), \
                patch.dict(module, _attempt=lambda: "000.999"):
            check(main(["--manual-once"]) == "000.999")

    attempt = module["_attempt"]
    whole = b"RFB 000.999\n"
    for parts in ([whole], [whole[i:i+1] for i in range(12)],
                  [whole[:2], whole[2:7], whole[7:]]):
        exercise(attempt, [(0.125, p) for p in parts], "000.999")
    for i in range(12):
        parts = [whole[:i]] if i else []
        exercise(attempt, [(0, p) for p in parts + [b"\xff"]], "mismatch")
    exercise(attempt, [(0, b"RAW_SENTINEL")], "mismatch")
    exercise(attempt, [(0, b"RFB "), (0, b"")], "eof")
    exercise(attempt, [], "error", (0, OSError("RAW_SENTINEL")))
    exercise(attempt, [(0, OSError("RAW_SENTINEL"))], "error")
    exercise(attempt, [], "deadline", (5, TimeoutError()))
    exercise(attempt, [], "deadline", (5, None))
    exercise(attempt, [(2, b"R"), (3, b"F")], "deadline")
    exercise(attempt, [(4.75, whole)], "deadline")
    exercise(attempt, [], "cancelled", (0, KeyboardInterrupt()))
    exercise(attempt, [(0, KeyboardInterrupt())], "cancelled")

    # Break two independent controls in memory. The same offline oracle must
    # reject each mutant for its operation trace, not a syntax/load failure.
    for old, new, chunks, expected in [
        ("peer.settimeout(remaining())", "peer.settimeout(5)",
         [(1, b"R"), (1, whole[1:])], "000.999"),
        ('return "mismatch"', 'peer.recv(1); return "mismatch"',
         [(0, b"!")], "mismatch"),
    ]:
        check(old in source)
        mutant = load(source.replace(old, new))["_attempt"]
        try:
            exercise(mutant, chunks, expected)
        except AssertionError:
            continue
        raise AssertionError


if __name__ == "__main__":
    sys.addaudithook(guard)
    output = io.StringIO()
    try:
        with contextlib.redirect_stdout(output), contextlib.redirect_stderr(output):
            verify()
        check(not output.getvalue() and not blocked)
    except (Exception, Violation):
        sys.exit("FAIL: offline C12 checks")
    print("PASS: offline C12 ordering, limits, stops and negative controls")
