# C12: one server-first greeting

Offline verification: `python3 -B Observations/C12/verify_offline.py`. This uses a
fake socket and clock. It cannot tell whether anything is listening on this Mac.

## Parent-only manual procedure

1. Review the exact offline-tested files and the full wave review. Present the
   following scope and stops to the user. Obtain separate, explicit consent for
   **one attempt on this Mac** before opening a socket. Without it, stop here.
   Plan approval, a flag, the terminal acknowledgement, and earlier offers of
   extra attempts are not consent.
2. One IPv4 TCP connection to numeric `127.0.0.1:5900`, without DNS, proxy,
   redirects or fallback. The five-second monotonic budget includes connection
   and all reads. Receive at most 12 bytes total; send no application data,
   not even a version reply. Close on a complete declaration, the first known
   mismatch, EOF, error, Ctrl-C or deadline. No probes, credentials, service
   changes, desktop access or input.
3. Only after consent, the parent runs `python3 -B Observations/C12/greeting.py --manual-once`
   in an interactive terminal. At the blank input line type `C12 consent reviewed`
   and press Return. Once started, the attempt is spent even on cancellation,
   timeout or connect failure. End the lane; do not resume or repeat.
4. Retain only the printed version (`ddd.ddd`) or stop category. EOF or timeout
   does not establish absence. A version identifies no process, account, session
   or surface. No result grants SC6 credit or authorizes C11.
