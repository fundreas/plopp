#!/usr/bin/env bash
# Project checks for Plopp. Exits non-zero if any check fails.
#
# Usage: tools/checks.sh [--clean]
#   --clean   delete .godot/ first, so the import runs like on a fresh checkout
#
# Environment:
#   GODOT     Godot binary to use (default: godot)
#
# Any engine output line that starts with ERROR/WARNING (also SCRIPT/USER
# variants) or reports a missing resource counts as a failure.

set -uo pipefail

cd "$(dirname "$0")/.." || exit 2

GODOT="${GODOT:-godot}"
CLEAN=0
for arg in "$@"; do
	case "$arg" in
		--clean) CLEAN=1 ;;
		*)
			echo "unknown argument: $arg" >&2
			exit 2
			;;
	esac
done

PROBLEM_RE='^(ERROR|WARNING|SCRIPT ERROR|SCRIPT WARNING|USER ERROR|USER WARNING|USER SCRIPT ERROR|USER SCRIPT WARNING)|Failed loading resource|Cannot open file|Resource file not found|Missing dependenc'
LOG_DIR="$(mktemp -d)"
trap 'rm -rf "$LOG_DIR"' EXIT

FAILED=()

strip_ansi() {
	sed -E 's/\x1b\[[0-9;]*m//g'
}

# run_godot <name> <args...>: runs Godot, prints its output, fails on a
# non-zero exit code or on any problem line in the output.
run_godot() {
	local name="$1"
	shift
	local log="$LOG_DIR/$name.log"
	"$GODOT" "$@" 2>&1 | strip_ansi >"$log"
	local code=${PIPESTATUS[0]}
	cat "$log"
	if [[ $code -ne 0 ]]; then
		echo ">> exit code $code"
		return 1
	fi
	if grep -Eq "$PROBLEM_RE" "$log"; then
		echo ">> problem lines:"
		grep -E "$PROBLEM_RE" "$log"
		return 1
	fi
	return 0
}

check() {
	local name="$1"
	shift
	echo
	echo "=== $name ==="
	if "$@"; then
		echo "--- PASS: $name"
	else
		echo "--- FAIL: $name"
		FAILED+=("$name")
	fi
}

check_version() {
	local want have
	want="$(tr -d '[:space:]' <.godot-version | tr '-' '.')"
	have="$("$GODOT" --version | tr -d '[:space:]')"
	echo "pinned: $want, running: $have"
	[[ "$have" == "$want".* || "$have" == "$want" ]]
}

check_import() {
	if [[ $CLEAN -eq 1 ]]; then
		rm -rf .godot
	fi
	run_godot import --headless --path . --import
}

check_main_scene() {
	run_godot main_scene --headless --path . --script res://tests/run_main_scene.gd
}

check_logic_tests() {
	run_godot logic_tests --headless --path . --script res://tests/run_tests.gd
}

gd_files() {
	find . -name '*.gd' -not -path './.godot/*' -not -path './build/*' -not -path './.git/*' | sort
}

check_gdlint() {
	local files
	mapfile -t files < <(gd_files)
	gdlint "${files[@]}"
}

check_gdformat() {
	local files
	mapfile -t files < <(gd_files)
	gdformat --check "${files[@]}"
}

check_web_export() {
	rm -rf build/web
	mkdir -p build/web
	# Keeps Godot from importing the exported icons as project resources.
	[[ -f build/.gdignore ]] || : >build/.gdignore
	run_godot web_export --headless --path . --export-release "Web" build/web/index.html || return 1
	local ok=0
	# The last three make the build installable on a phone's home screen.
	for f in index.html index.wasm index.pck index.js \
		index.manifest.json index.service.worker.js index.apple-touch-icon.png; do
		if [[ -s "build/web/$f" ]]; then
			echo "build/web/$f: $(stat -c %s "build/web/$f") bytes"
		else
			echo ">> missing or empty: build/web/$f"
			ok=1
		fi
	done
	# Opened from the home screen the game has no address bar or browser buttons.
	if ! grep -q '"display":"standalone"' build/web/index.manifest.json ||
		! grep -q 'apple-mobile-web-app-capable' build/web/index.html; then
		echo ">> the Web build lacks the home screen app parts (standalone, Apple meta tags)"
		ok=1
	fi
	# The page is web/shell.html: the loading screen, taken away by the splash scene.
	if ! grep -q 'id="loader-name">Fundreas<' build/web/index.html ||
		! grep -q 'window.ploppReady' build/web/index.html ||
		grep -q '\$GODOT_' build/web/index.html; then
		echo ">> the Web build lacks the loading screen of web/shell.html (or a placeholder is left)"
		ok=1
	fi
	# A hidden page runs no frames: the page itself silences the audio context.
	if ! grep -q 'window.ploppAudio' build/web/index.html; then
		echo ">> the Web build lacks the script that silences a hidden page"
		ok=1
	fi
	# The grip sound loops in the browser itself (the engine's loop has a gap).
	if ! grep -q 'window.ploppLoopStart' build/web/index.html; then
		echo ">> the Web build lacks the script that loops the grip sound seamlessly"
		ok=1
	fi
	return $ok
}

check "Godot version matches .godot-version" check_version
check "Import (godot --headless --import)" check_import
check "Main scene starts and quits headless" check_main_scene
check "Logic and flow tests (tests/run_tests.gd)" check_logic_tests
check "gdlint" check_gdlint
check "gdformat --check" check_gdformat
check "Web export" check_web_export

echo
if [[ ${#FAILED[@]} -eq 0 ]]; then
	echo "All checks passed."
	exit 0
fi
echo "FAILED checks:"
printf '  - %s\n' "${FAILED[@]}"
exit 1
