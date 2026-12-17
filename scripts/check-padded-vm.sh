#!/bin/bash
# One disposable test run, in a persistent, dedicated macOS installation.
set -euo pipefail
cd "$(dirname "$0")/.."
export LIMA_HOME="$HOME/.padded-lima"
vm=padded
instance="$LIMA_HOME/$vm"
gui=false
if [[ $# == 1 && $1 == --gui ]]; then
  gui=true
elif [[ $# != 0 ]]; then
  echo "Usage: bash scripts/check-padded-vm.sh [--gui]" >&2
  exit 2
fi

# Serialize the build, start and stop. A second run must not stop the first.
if [[ ${PADDED_VM_LOCKED:-} != 1 ]]; then
  mkdir -p -m 700 "$LIMA_HOME"
  export PADDED_VM_LOCKED=1
  exec lockf -t 0 "$LIMA_HOME/_run.lock" /bin/bash scripts/check-padded-vm.sh "$@"
fi

preflight() {
  local free pressure
  free=$(df -k "$HOME" | awk 'END {print int($4/1048576)}')
  pressure=$(sysctl -n kern.memorystatus_vm_pressure_level)
  echo "Host: $free GiB free, memory pressure $pressure (normal = 1)"
  if [[ "$pressure" != 1 || "$free" -lt "$1" ]]; then
    echo "Skipping VM: need normal memory pressure and at least $1 GiB free." >&2
    exit 75
  fi
}

remove_installer=false
boot_timeout=5m
if [[ ! -f "$instance/disk" ]]; then
  # Allow for the IPSW, installation and a potential full copy of the download.
  preflight 180
  boot_timeout=90m
  # Lima shares the download cache between all LIMA_HOME directories. Don't
  # prune it globally or remove an installer already cached by someone else.
  url=$(awk '/^- location:/ {print $3}' scripts/padded-vm.yaml)
  key=$(printf %s "$url" | shasum -a 256 | cut -d ' ' -f 1)
  cache="$HOME/Library/Caches/lima/download/by-url-sha256/$key"
  if [[ ! -e "$cache/data" ]]; then remove_installer=true; fi
else
  preflight 100
fi
bash scripts/build-padded.sh --adhoc
if "$gui"; then
  work=.build/padded-adhoc
  bash scripts/build-padded-session-check.sh
fi
if [[ ! -d "$instance" ]]; then
  limactl create --tty=false --name="$vm" scripts/padded-vm.yaml
fi
config=$(limactl list --format '{{.Status}} {{.VMType}} {{.CPUs}} {{.Memory}} {{.Disk}} {{len .Config.Mounts}}' "$vm")
if [[ "$config" != "Stopped vz 4 4294967296 51539607552 0" ]]; then
  echo "Expected stopped 4 CPU / 4 GiB / 48 GiB lab without mounts, got: $config" >&2
  exit 1
fi
preflight 100
stop_guest() {
  local output
  # Lima 2.3.1 can leave its display host agent behind after VZ stops.
  # Only clean up that process when both this stop and inventory agree.
  if ! output=$(limactl stop "$vm" 2>&1); then
    echo "$output" >&2
    [[ $output == *"[VZ] - vm state change: stopped"* &&
       $(limactl list --format '{{.Status}} {{.Errors}}' "$vm") == "Broken [host agent is running but driver is not]" ]] || return 1
    limactl stop --force "$vm" || return 1
  fi
  test "$(limactl list --format '{{.Status}}' "$vm")" = Stopped || exit 1
}
shutdown() {
  trap - EXIT
  stop_guest || exit 1
  du -sh "$instance"
}
trap shutdown EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
# start can also resume an interrupted first installation.
limactl start --tty=false --timeout="$boot_timeout" "$vm"
if "$remove_installer" && [[ -f "$instance/disk.patched" && -f "$cache/url" && "$(cat "$cache/url")" == "$url" ]]; then
  rm -f "$cache/data"
fi
guest() {
  timeout -k 10 120 limactl shell --workdir=/ "$vm" "$@"
}
guest /bin/bash -seu <<'GUEST'
  test "$(sysctl -n kern.hv_vmm_present)" = 1
  test "$(id -un)" = labadmin
  test "$(sw_vers -buildVersion)" = 26B131
  sw_vers
  sysctl hw.ncpu hw.memsize
  df -h /System/Volumes/Data
  test "$(sudo -k -S -p "" /usr/bin/id -u < "$HOME/password")" = 0
  echo "PASS: guest administrator."
  # Synthetic fixture in a temporary file keychain, independent of login and Touch ID.
  work=$(mktemp -d)
  keychain="$work/probe.keychain-db"
  trap 'security delete-keychain "$keychain"; rmdir "$work"' EXIT
  security create-keychain -p synthetic "$keychain"
  security add-generic-password -a fixture -s padded-test -w dummy "$keychain"
  security lock-keychain "$keychain"
  security unlock-keychain -p synthetic "$keychain"
  test "$(security find-generic-password -a fixture -s padded-test -w "$keychain")" = dummy
  echo "PASS: password unlock of temporary file keychain."
GUEST
COPYFILE_DISABLE=1 tar -C .build/padded-adhoc -cf - Padded.app | guest /bin/bash -eu -c '
  work=$(mktemp -d)
  trap "rm -rf -- \"$work\"" EXIT
  cd "$work"
  tar -xf -
  codesign --verify --deep --strict Padded.app
  # The agent exits before opening a channel when no session ticket is supplied.
  Padded.app/Contents/MacOS/Padded --padded-domain-agent
  echo "PASS: Padded.app signature and agent entry point (no GUI or connection)."
'
if "$gui"; then
  guest /bin/bash -s < Tests/PaddedVM/setup.sh
  if [[ $(guest stat -f %Su /dev/console) != paddeda ]]; then
    preflight 100
    stop_guest
    limactl start --tty=false --timeout=5m "$vm"
  fi
  preflight 100
  COPYFILE_DISABLE=1 tar -C "$work" -cf - Padded.app SessionCheck |
    timeout -k 10 360 limactl shell --workdir=/ "$vm" /bin/bash -c "$(cat Tests/PaddedVM/run.sh)"
fi
