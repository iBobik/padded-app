#!/bin/bash
# Run through Lima inside the dedicated guest, never on a developer Mac.
set -euo pipefail
[[ $(sysctl -n kern.hv_vmm_present) == 1 && $(id -un) == labadmin &&
   $(sw_vers -buildVersion) == 26B131 && "$HOME" == /Users/labadmin.guest ]]
umask 077
lab="$HOME/.padded-fixtures"
mkdir -p "$lab"
admin() { sudo -k -S -p '' "$@" < "$HOME/password"; }
for user in paddeda paddedb; do
  if ! id "$user" >/dev/null 2>&1; then
    [[ ! -e /Users/$user && ! -e "$lab/$user" ]]
    /usr/bin/openssl rand -hex 20 > "$lab/$user"
    admin /bin/bash -ec '/usr/sbin/sysadminctl -addUser "$1" -fullName "$1" -password - < "$2"' \
      bash "$user" "$lab/$user"
    dscl . -read "/Users/$user" GeneratedUID > "$lab/$user.id"
    # Apply the same first-login setup preferences Lima prepared for labadmin.
    prefs="/Users/$user/Library/Preferences"
    admin install -d -o "$user" -g staff -m 700 "$prefs"
    admin install -o "$user" -g staff -m 600 "$HOME/Library/Preferences/com.apple.SetupAssistant.plist" "$prefs/"
  fi
  dscl . -read "/Users/$user" GeneratedUID | cmp - "$lab/$user.id"
  [[ -s "$lab/$user" && " $(id -Gn "$user") " != *" admin "* ]]
  dscl . -authonly "$user" < "$lab/$user"
  echo "Standard guest account: $user ($(id -u "$user"))"
done
if ! dseditgroup -o checkmember -m paddedb com.apple.access_screensharing; then
  admin dseditgroup -o edit -a paddedb -t user com.apple.access_screensharing
fi
admin launchctl enable system/com.apple.screensharing
if ! admin launchctl print system/com.apple.screensharing >/dev/null 2>&1; then
  admin launchctl bootstrap system /System/Library/LaunchDaemons/com.apple.screensharing.plist
fi
# sysadminctl needs a graphical security session, not the SSH session.
if ! admin sysadminctl -autologin status 2>&1 | grep -q paddeda; then
  admin launchctl print loginwindow >/dev/null
  job=cz.poboril.padded.lab-login
  plist="$lab/$job.plist"
  cat > "$plist" <<PLIST
<plist version="1.0"><dict>
<key>Label</key><string>$job</string>
<key>LimitLoadToSessionType</key><string>LoginWindow</string>
<key>ProgramArguments</key><array>
<string>/usr/sbin/sysadminctl</string><string>-autologin</string><string>set</string>
<string>-userName</string><string>paddeda</string><string>-password</string><string>-</string>
</array>
<key>StandardInPath</key><string>$lab/paddeda</string>
<key>StandardErrorPath</key><string>$lab/setup.log</string>
</dict></plist>
PLIST
  admin chown root:wheel "$plist"
  trap 'admin launchctl bootout "loginwindow/$job"; rm -f "$plist"' EXIT
  admin launchctl bootstrap loginwindow "$plist"
  admin launchctl kickstart "loginwindow/$job"
  for i in {1..15}; do
    if admin sysadminctl -autologin status 2>&1 | grep -q paddeda; then break; fi
    sleep 1
  done
fi
admin sysadminctl -autologin status 2>&1 | grep paddeda
