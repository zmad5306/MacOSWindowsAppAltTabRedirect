#!/bin/zsh
set -euo pipefail

# Restart only this user's WindowManager. Keep Dock and input utilities running.
repo_root="${0:A:h:h}"
current_uid="$(/usr/bin/id -u)"
expected_path="/System/Library/CoreServices/WindowManager.app/Contents/MacOS/WindowManager"

case "${1:-}" in
    --help)
        print 'Usage: repair-window-management.command [--check]'
        print 'Save local diagnostics and restart Apple WindowManager without restarting Dock.'
        print -r -- '--check prints process information without restarting anything.'
        exit 0
        ;;
    ''|--check) ;;
    *) print -u2 'Unknown argument. Use --help.'; exit 2 ;;
esac

window_manager_pid="$(/usr/bin/pgrep -u "$current_uid" -x WindowManager || true)"
if [[ -z "$window_manager_pid" || "$window_manager_pid" == *$'\n'* ]]; then
    print -u2 'Expected one WindowManager process for the current user; nothing restarted.'
    exit 1
fi
if [[ "$(/bin/ps -p "$window_manager_pid" -o comm=)" != "$expected_path" ]]; then
    print -u2 'WindowManager executable did not match the system app; nothing restarted.'
    exit 1
fi
dock_before="$(/usr/bin/pgrep -u "$current_uid" -x Dock || true)"
print "WindowManager PID: $window_manager_pid"
print "Dock PID: ${dock_before:-not running}"
[[ "${1:-}" == --check ]] && exit 0

/bin/mkdir -p "$repo_root/dist/diagnostics"
capture_dir="$(/usr/bin/mktemp -d "$repo_root/dist/diagnostics/windowmanager-recovery-$(/bin/date +%Y%m%d-%H%M%S)-XXXXXX")"
/bin/date -u > "$capture_dir/time.txt"
/bin/ps -p "$window_manager_pid${dock_before:+,$dock_before}" -o pid,stat,etime,comm > "$capture_dir/before.txt"
/usr/bin/sample "$window_manager_pid" 2 -file "$capture_dir/WindowManager.txt" > "$capture_dir/sample-output.txt" 2>&1 || true
if [[ -n "$dock_before" ]]; then
    /usr/bin/sample "$dock_before" 2 -file "$capture_dir/Dock.txt" >> "$capture_dir/sample-output.txt" 2>&1 || true
fi
if [[ -f /tmp/windows-alt-tab-redirect-status.txt ]]; then
    /bin/cp /tmp/windows-alt-tab-redirect-status.txt "$capture_dir/redirect-status.txt"
fi

# Recheck identity after sampling before sending the signal.
if [[ "$(/bin/ps -p "$window_manager_pid" -o comm=)" != "$expected_path" ]]; then
    print -u2 'WindowManager changed during capture; nothing restarted.'
    exit 1
fi
/bin/kill -TERM "$window_manager_pid"

replacement_pid=''
for attempt in {1..20}; do
    candidate_pid="$(/usr/bin/pgrep -u "$current_uid" -x WindowManager || true)"
    if [[ -n "$candidate_pid" && "$candidate_pid" != "$window_manager_pid" ]]; then
        replacement_pid="$candidate_pid"
        break
    fi
    /bin/sleep 0.25
done
if [[ -z "$replacement_pid" ]]; then
    print -u2 "WindowManager did not relaunch within five seconds. Diagnostics: $capture_dir"
    exit 1
fi
dock_after="$(/usr/bin/pgrep -u "$current_uid" -x Dock || true)"
{
    print "WindowManager: $window_manager_pid -> $replacement_pid"
    print "Dock before: $dock_before"
    print "Dock after: $dock_after"
} | /usr/bin/tee "$capture_dir/result.txt"
if [[ "$dock_after" != "$dock_before" ]]; then
    print -u2 'Dock also changed during the test; this was not an isolated recovery.'
    exit 1
fi
print "WindowManager restarted. Try clicking Dock; process relaunch alone does not verify clicks."
print "Diagnostics: $capture_dir"
