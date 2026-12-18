#!/bin/bash
# tests/run.sh            every headless test, a few at a time
# tests/run.sh save 27 54 just these
# Each run gets its own throwaway user folder, so real saves are never in reach.
# The screenshot rigs (they need a window) are not part of this.
cd "$(dirname "$0")/.." || exit 1
export GODOT=${GODOT:-$(dirname "$PWD")/Godot_v4.6.2-stable_linux.x86_64}
export OUT=${OUT:-$(mktemp -d /tmp/dudespace-tests.XXXX)}
ALL="save lua 1 2 3 4 5 6 7 8 9 10 12 13 15 16 18 19 20 21 22 24 26 27 31 33 36 37 40 41 42 43 44 45 46 47 48 51 52 53 54 56 57 58 59"
one() {
	u=$(mktemp -d "$OUT/user.XXXX"); log="$OUT/$1.log"
	if [ "$1" = save ]; then scene=tests/save_test.tscn; elif [ "$1" = lua ]; then scene=tests/lua_test.tscn; else scene=scenes/main.tscn; export CTD_TEST=$1; fi
	[ "$1" = 59 ] && export CTD_GALAXY=sloom
	DUDE_TEST=1 XDG_DATA_HOME=$u timeout -k 5 280 "$GODOT" --headless --path . "$scene" --quit-after 6000 > "$log" 2>&1 < /dev/null
	rc=$?; rm -rf "$u"
	# exit-time object counts vary from run to run; real errors do not
	bad=$(grep -E '^(SCRIPT |USER )?ERROR|handle_crash' "$log" | grep -vcE 'resources still in use|save import: save_71|RID')
	bad=$((bad + $(grep -cE '\bFAIL\b|SILENT!|BLANK PANELS|SILENT MODULES|ObjectDB instances leaked' "$log")))
	# a test that promises a verdict has to reach it
	case $1 in 58|59) grep -q 'RESULT: PASS' "$log" || bad=$((bad + 1));; esac
	if [ $rc -ne 0 ] || [ "$bad" -gt 0 ]; then echo "FAIL $1 (exit $rc, $bad errors)"; else echo "ok   $1"; fi
}
export -f one
echo "logs: $OUT"
printf '%s\n' ${@:-$ALL} | xargs -P "${JOBS:-6}" -I{} bash -c 'one {}' | tee "$OUT/summary.txt"
! grep -q '^FAIL' "$OUT/summary.txt"
