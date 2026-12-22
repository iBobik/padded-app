#!/bin/bash
# Only for the disposable Codemagic macOS build VM. No changes to the runner login.
set -euo pipefail
cd "$(dirname "$0")/.."
stage=environment
finish() {
  local status=$?
  if [[ -n ${fixtures:-} ]]; then rm -rf "$fixtures"; fi
  if (( status != 0 )); then echo "FAIL: stage=$stage status=$status elapsed=${SECONDS}s"; fi
}
fixtures=
trap finish EXIT
step() { stage=$1; echo "=== $stage (${SECONDS}s) ==="; }

if [[ -z ${CM_BUILD_ID:-} || -z ${CM_PROJECT_ID:-} || ${CM_BUILD_DIR:-} != "$PWD" ||
      $(uname -m) != arm64 || $(sysctl -n kern.hv_vmm_present) != 1 ]]; then
  echo "Requires a Codemagic Apple Silicon build VM."
  exit 2
fi
sw_vers
sysctl hw.ncpu hw.memsize
df -h /System/Volumes/Data
[[ $(sw_vers -productVersion) == 27.* ]]
if [[ $(sw_vers -buildVersion) != 26B131 ]]; then
  echo "NOTE: different from Lima build 26B131; results apply to the reported build."
fi
step sudo
[[ $(sudo -n id -u) == 0 ]]
step console-A
a=$(id -u)
[[ $a -ge 501 ]]
# The runner can receive SSH before launchd publishes the GUI domain.
for _ in {1..30}; do
  if [[ $(stat -f %u /dev/console) == "$a" ]] && sudo -n launchctl print "gui/$a" >/dev/null 2>&1; then
    break
  fi
  sleep 1
done
[[ $(stat -f %u /dev/console) == "$a" ]]
sudo -n launchctl print "gui/$a" >/dev/null
if ! pgrep -u "$a" -x Finder >/dev/null; then
  echo "NOTE: Finder absent; checking the GUI with AppKit directly."
fi
echo "PASS: runner has a GUI session, console UID $a"

step local-build
codesign --verify --deep --strict .build/padded-adhoc/Padded.app
codesign --verify --strict .build/padded-adhoc/SessionCheck

step create-domains
fixtures=$(mktemp -d)
domains=(paddedb paddedc paddedd paddede)
for user in "${domains[@]}"; do
  if id "$user" >/dev/null 2>&1 || [[ -e /Users/$user || -L /Users/$user ]]; then
    echo "Refusing to reuse an account or home."
    exit 1
  fi
  /usr/bin/openssl rand -hex 20 > "$fixtures/$user"
  sudo -n sysadminctl -addUser "$user" -fullName "$user" -password - < "$fixtures/$user"
  dscl . -read "/Users/$user" GeneratedUID > "$fixtures/$user.id"
  [[ $(id -u "$user") -gt 501 && " $(id -Gn "$user") " != *" admin "* ]]
  dscl . -authonly "$user" < "$fixtures/$user"
  echo "PASS: fresh standard account $user authenticated"
done
step first-login-domains
# On macOS 27, UserAccountUpdater can schedule MiniBuddy for a new user
# even with DidSee* set. See https://github.com/trycua/cua/pull/4027.
# Generate only version/setup state for the new fixture, never copy A's prefs.
python3 - "$fixtures" "$(sw_vers -buildVersion)" "$(sw_vers -productVersion)" <<'PY'
import pathlib, plistlib, re, sys

directory, build, version = sys.argv[1:]
match = re.fullmatch(r"(\d+)([A-Z])(\d+)", build)
if not match or not re.fullmatch(r"27\.\d+(\.\d+)?", version):
    sys.exit("Unsupported macOS release for first-login fixture")
major, train, daily = int(match[1]), ord(match[2]) - ord("A"), int(match[3])
product, minor, patch = (list(map(int, version.split("."))) + [0])[:3]
if daily >= 2048 or minor >= 256 or patch >= 256:
    sys.exit("Unsupported macOS version stamp")
login = {
    "BuildVersionStampAsString": build,
    "BuildVersionStampAsNumber": major << 21 | train << 16 | daily << 5,
    "SystemVersionStampAsString": version,
    "SystemVersionStampAsNumber": product << 24 | minor << 16 | patch << 8,
}
setup = {
    "LastPreLoginTasksPerformedBuild": build,
    "LastPreLoginTasksPerformedVersion": version,
    "LastSeenBuddyBuildVersion": build,
    "LastSeenCloudProductVersion": version,
    "LastSeenDiagnosticsProductVersion": version,
    "LastSeenAgeRangeSelectionProductVersion": version,
    "LastSeenGlassTintUpsellProductVersion": version,
    "MiniBuddyLaunchReason": 0,
    "MiniBuddyShouldLaunchToResumeSetup": False,
    "SkipExpressSettingsUpdating": True,
    "SkipFirstLoginOptimization": True,
}
for pane in ("Accessibility ActivationLock AppStore AppearanceSetup ApplePaySetup "
             "CloudSetup LockdownMode Privacy ScreenTime SetupSequence SiriSetup "
             "SyncSetup SyncSetup2 TermsOfAddress TouchIDSetup iCloudLoginForStorageServices").split():
    setup["DidSee" + pane] = True
for name, data in [("loginwindow", login), ("com.apple.SetupAssistant", setup)]:
    (pathlib.Path(directory) / (name + ".plist")).write_bytes(plistlib.dumps(data))
PY
for user in "${domains[@]}"; do
  prefs="/Users/$user/Library/Preferences"
  sudo -n install -d -o "$user" -g staff -m 700 "$prefs"
  for name in loginwindow com.apple.SetupAssistant; do
    sudo -n install -o "$user" -g staff -m 600 "$fixtures/$name.plist" "$prefs/"
    sudo -n cmp "$fixtures/$name.plist" "$prefs/$name.plist"
  done
done

step sharing-access
group=com.apple.access_screensharing
if ! dscl . -read "/Groups/$group" >/dev/null 2>&1; then
  sudo -n dseditgroup -o create "$group"
  sudo -n dseditgroup -o edit -a "$(id -un)" -t user "$group"
fi
for user in "${domains[@]}"; do
  sudo -n dseditgroup -o edit -a "$user" -t user "$group"
  dseditgroup -o checkmember -m "$user" "$group"
done

step sharing-service
service=system/com.apple.screensharing
sudo -n launchctl enable "$service"
if ! sudo -n launchctl print "$service" >/dev/null 2>&1; then
  sudo -n launchctl bootstrap system /System/Library/LaunchDaemons/com.apple.screensharing.plist
fi
sudo -n launchctl kickstart -k "$service"
sudo -n launchctl print "$service" >/dev/null
echo "PASS: launchd accepted Screen Sharing restart"

step session-check
COPYFILE_DISABLE=1 tar -C .build/padded-adhoc -cf - Padded.app SessionCheck |
  bash Tests/PaddedVM/run.sh --codemagic "$fixtures"
echo "PASS: Codemagic A/B session check (${SECONDS}s)"
