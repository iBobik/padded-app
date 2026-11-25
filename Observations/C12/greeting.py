"""One server-first declaration; importing this module does not open a socket."""

import socket
import sys
import time


def _attempt(clock=time.monotonic):
    deadline = clock() + 5

    def remaining():
        budget = deadline - clock()
        if budget <= 0:
            raise TimeoutError
        return budget

    try:
        remaining()
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM, socket.IPPROTO_TCP) as peer:
            peer.settimeout(remaining())
            peer.connect(("127.0.0.1", 5900))
            seen = bytearray()
            while len(seen) < 12:
                peer.settimeout(remaining())
                chunk = peer.recv(12 - len(seen))
                remaining()
                if not chunk:
                    return "eof"
                for byte in chunk:
                    expected = b"RFB ddd.ddd\n"[len(seen)]
                    if expected == ord("d"):
                        valid = 48 <= byte <= 57
                    else:
                        valid = byte == expected
                    if not valid:
                        return "mismatch"
                    seen.append(byte)
        remaining()
        return seen[4:11].decode("ascii")
    except KeyboardInterrupt:
        return "cancelled"
    except (TimeoutError, socket.timeout):
        return "deadline"
    except OSError:
        return "error"


def main(args):
    try:
        if args != ["--manual-once"] or not sys.stdin.isatty():
            return "refused"
        # Operator interlock only; the parent owns the separate consent record.
        if input() != "C12 consent reviewed":
            return "refused"
        return _attempt()
    except KeyboardInterrupt:
        return "cancelled"
    except (EOFError, OSError):
        return "refused"


if __name__ == "__main__":
    print(main(sys.argv[1:]))
