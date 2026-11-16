#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../share/window-resize.fn"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
LOG_FILE="$tmp/log"
mode=stuck
xprop() {
  if [[ "$2" == 0x9 ]]; then
    echo 'WM_NAME(STRING) = "Design - Autodesk Fusion (Education License) "'
    echo "_NET_WM_PID(CARDINAL) = ${owner_pid:-42}"
    return
  fi
  echo 'WM_NAME(STRING) = "Fusion360"'
  echo 'WM_CLASS(STRING) = "steam_proton", "steam_proton"'
  echo "_WINE_HWND_STYLE(CARDINAL) = ${style:-2516844544}"
  echo "_WINE_HWND_EXSTYLE(CARDINAL) = ${exstyle:-262528}"
  echo 'WM_TRANSIENT_FOR(WINDOW): window id # 0x9'
  echo '_NET_WM_PID(CARDINAL) = 42'
  if [[ "$mode" == good ]]; then
    echo '_NET_WM_ALLOWED_ACTIONS(ATOM) = _NET_WM_ACTION_MOVE, _NET_WM_ACTION_RESIZE'
  elif [[ "$mode" != missing_actions ]]; then
    echo '_NET_WM_ALLOWED_ACTIONS(ATOM) = _NET_WM_ACTION_MOVE'
  fi
  if [[ "$mode" == fixed ]]; then
    echo ' program specified minimum size: 258 by 259'
    echo ' program specified maximum size: 258 by 259'
  fi
}
xdotool() {
  case "$1" in
    search) [[ "$mode" == gone ]] || echo 123 ;;
    *) echo "$*" >> "$tmp/operations" ;;
  esac
  return 0
}
sleep() { :; }
# Known stuck panel: debounce, recover once, never repeatedly flicker.
repair_fusion_panel_resize
[[ ! -f "$tmp/operations" ]]
repair_fusion_panel_resize
[[ ! -f "$tmp/operations" ]]
SECONDS=$((SECONDS+2))
repair_fusion_panel_resize
[[ "$(cat "$tmp/operations")" == $'windowunmap 123\nwindowmap 123' ]]
repair_fusion_panel_resize
[[ "$(wc -l < "$tmp/operations")" == 2 ]]
# Destroyed/hidden windows release tracking state.
mode=gone; repair_fusion_panel_resize
[[ ${#_fusion_resize_repaired[@]} == 0 ]]
# Healthy panels, missing WM data, real size constraints, layered panels,
# fixed-style windows, and another process's dialogs must not be touched.
for mode in good missing_actions fixed; do
  ! _fusion_resize_candidate 123 >/dev/null
done
mode=stuck
exstyle=786560; ! _fusion_resize_candidate 123 >/dev/null; unset exstyle
style=2516582400; ! _fusion_resize_candidate 123 >/dev/null; unset style
owner_pid=99; ! _fusion_resize_candidate 123 >/dev/null; unset owner_pid
# A transient mismatch which resolves during debounce must not be remapped.
repair_fusion_panel_resize
mode=good; SECONDS=$((SECONDS+2)); repair_fusion_panel_resize
[[ ${#_fusion_resize_pending[@]} == 0 ]]
[[ "$(wc -l < "$tmp/operations")" == 2 ]]
echo 'PASS: resize recovery, debounce, one-shot guard, cleanup, exclusions and transient updates'
