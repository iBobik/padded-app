#!/bin/bash
# Executed in the guest. stdin is a tar of the host-built app and probe.
set -euo pipefail
[[ $(sysctl -n kern.hv_vmm_present) == 1 ]]
if [[ ${1:-} == --codemagic ]]; then
  [[ -n ${CM_BUILD_ID:-} && -n ${CM_PROJECT_ID:-} && ${CM_BUILD_DIR:-} == "$PWD" &&
     $(stat -f %u /dev/console) == "$(id -u)" && $(id -u) -ge 501 ]]
  host=$(id -un)
  lab=$2
  admin() { sudo -n "$@"; }
else
  [[ $(id -un) == labadmin && $(sw_vers -buildVersion) == 26B131 && "$HOME" == /Users/labadmin.guest ]]
  host=paddeda
  lab="$HOME/.padded-fixtures"
  admin() { sudo -k -S -p '' "$@" < "$HOME/password"; }
  dscl . -read /Users/paddeda GeneratedUID | cmp - "$lab/paddeda.id"
  [[ $(id -u paddeda) -gt 501 ]]
fi
dscl . -read /Users/paddedb GeneratedUID | cmp - "$lab/paddedb.id"
a=$(id -u "$host")
b=$(id -u paddedb)
[[ "$a" != "$b" && "$b" -gt 501 ]]
work=$(mktemp -d /Users/Shared/padded-vm.XXXXXX)
cd "$work"
job=cz.poboril.padded.check.${work##*.}
cleanup() {
  local status=$?
  if [[ -n ${CM_BUILD_ID:-} && -f "$HOME/Library/Logs/Padded/sessions.log" ]]; then
    tail -n 120 "$HOME/Library/Logs/Padded/sessions.log" || true
  fi
  for uid in "$a" "$b"; do
    admin launchctl bootout "gui/$uid/$job" 2>/dev/null || true
  done
  if (( status != 0 )) && [[ ${reported:-no} != yes ]]; then
    cat "$a.log" "$b.log" 2>/dev/null || true
  fi
  if [[ -n ${app_pid:-} ]] && pgrep -u "$a" -x Padded | grep -Fxq "$app_pid"; then
    admin kill -TERM "$app_pid" || true
  fi
  rm -rf "$work"
}
trap cleanup EXIT
tar -xf -
codesign --verify --deep --strict Padded.app
mkdir MacOS
mv SessionCheck MacOS/
ln -s Padded.app/Contents/Frameworks Frameworks
chmod 755 . MacOS
admin install -m 400 -o "$host" "$lab/paddedb" fixture
if [[ ${1:-} == --codemagic ]]; then
  # Bind the password-change test to this build's newly created fixture.
  awk '/^GeneratedUID: / { print $2 }' "$lab/paddedb.id" > fixture.uuid
  for user in paddedc paddedd paddede; do
    dscl . -read "/Users/$user" GeneratedUID | cmp - "$lab/$user.id"
    admin install -m 400 -o "$host" "$lab/$user" "$user"
    awk '/^GeneratedUID: / { print $2 }' "$lab/$user.id" > "$user.uuid"
  done
fi
admin install -m 644 -o "$host" /dev/null challenge
admin install -m 644 -o paddedb /dev/null response
admin install -m 644 -o paddedb /dev/null motion
admin install -m 644 -o paddedb /dev/null screens
admin install -m 644 -o paddedb /dev/null retina
admin install -m 644 -o paddedb /dev/null agent.log
code=$(od -An -N4 -tu4 /dev/urandom | tr -d ' ')
for uid in "$a" "$b"; do
  admin install -m 644 -o "$uid" /dev/null "$uid.log"
  cat > "$uid.plist" <<PLIST
<plist version="1.0"><dict>
<key>Label</key><string>$job</string>
<key>ProgramArguments</key><array>
<string>$work/MacOS/SessionCheck</string><string>$work</string><string>$code</string>
</array>
<key>StandardOutPath</key><string>$work/$uid.log</string>
<key>StandardErrorPath</key><string>$work/$uid.log</string>
<key>RunAtLoad</key><true/>
</dict></plist>
PLIST
  admin chown root:wheel "$uid.plist"
done
if [[ ${1:-} != --codemagic ]]; then
  for i in {1..120}; do
    if pgrep -u "$a" -x Finder >/dev/null; then break; fi
    sleep 1
  done
  pgrep -u "$a" -x Finder >/dev/null
fi
# A virtual login can take ownership of /dev/console. The probe verifies
# OnConsole, UID and audit ID from inside the GUI before opening a connection.
case $(stat -f %Su /dev/console) in "$host"|paddedb) ;; *) exit 1 ;; esac
if pgrep -u "$a" -x 'Setup Assistant' >/dev/null; then
  echo 'Finish Setup Assistant in A before testing.' >&2
  exit 1
fi
if pgrep -u "$a" -x Padded >/dev/null; then echo 'Padded already running' >&2; exit 1; fi
admin launchctl asuser "$a" sudo -u "$host" -H open -n "$work/Padded.app"
for i in {1..30}; do
  if app_pid=$(pgrep -u "$a" -x Padded); then break; fi
  sleep 1
done
[[ -n "$app_pid" ]]
echo "Padded started in A (pid $app_pid)"
admin launchctl bootstrap "gui/$a" "$work/$a.plist"
started=false
assistant_ticks=0
limit=160
if [[ ${1:-} == --codemagic ]]; then limit=390; fi
deadline=$((SECONDS + limit))
next_report=$((SECONDS + 15))
lines=0
while (( SECONDS < deadline )); do
  if [[ ${1:-} == --codemagic ]] && (( SECONDS >= next_report )); then
    end=$(wc -l < "$a.log")
    if (( end > lines )); then
      sed -n "$((lines+1)),${end// /}p" "$a.log"
      lines=$end
    fi
    next_report=$((SECONDS + 15))
  fi
  if grep -qE '^(FAIL:|PASS: VM round trip)' "$a.log" "$b.log"; then break; fi
  if ! "$started"; then
    if pgrep -u paddedb -x 'Setup Assistant' >/dev/null; then
      assistant_ticks=$((assistant_ticks + 1))
      if [[ ${1:-} == --codemagic && $assistant_ticks -ge 5 ]]; then
        echo "Setup Assistant persists; starting B's accessibility fallback"
        started=true
      fi
    elif pgrep -u paddedb -x Finder >/dev/null; then
      echo "Starting marker in B"
      started=true
    fi
    if "$started"; then admin launchctl bootstrap "gui/$b" "$work/$b.plist"; fi
  fi
  sleep 1
done
tail -n "+$((lines+1))" "$a.log"
cat "$b.log"
if [[ ${1:-} == --codemagic ]]; then
  if "$started" && ! grep -q '^B marker running in audit ' "$b.log"; then
    echo "INCOMPLETE: B marker did not confirm its audit session; launchd status:"
    admin launchctl print "gui/$b/$job" | grep -E '^[[:space:]]*(state|pid|runs|last exit code|last terminating signal) =' || true
  fi
  cat agent.log
  admin launchctl print "gui/$b" | grep 'cz.poboril.padded.session' || true
fi
reported=yes
if grep -q '^Session offer: stage=5 flags=95 ' "$a.log"; then
  echo 'FAIL: unsupported session offer after authentication (also seen in Lima with launchctl alone).'
  exit 1
fi
if pgrep -u paddedb -x 'Setup Assistant' >/dev/null; then
  echo 'B is in Setup Assistant; finish first login before testing input.' >&2
  exit 1
fi
sysctl vm.swapusage kern.memorystatus_vm_pressure_level
if ! grep -q '^PASS: VM round trip' "$a.log"; then
  echo "FAIL: no completed round trip (B marker launched: $started)"
  exit 1
fi
