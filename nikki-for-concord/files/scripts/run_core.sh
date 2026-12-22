#!/bin/sh

. "/etc/nikki-for-concord/scripts/include.sh"

PROG="$1"
CORE_HOME="$2"
PROFILE_PATH="$3"

prepare_files

FIFO="$TEMP_DIR/core-output.fifo"
CORE_PID=""
READER_PID=""

cleanup() {
	[ -n "$READER_PID" ] && kill "$READER_PID" 2>/dev/null
	rm -f "$FIFO"
}

forward_signal() {
	[ -n "$CORE_PID" ] && kill "-$1" "$CORE_PID" 2>/dev/null
}

trap cleanup EXIT
trap 'forward_signal HUP' HUP
trap 'forward_signal TERM' TERM
trap 'forward_signal INT' INT

rm -f "$FIFO"
if ! mkfifo "$FIFO"; then
	log "Core" "Failed to create the core log pipe; starting without timestamps."
	if [ "$CORE_HOME" = "$RUN_DIR" ]; then
		exec "$PROG" run -d "$CORE_HOME" >> "$CORE_LOG_PATH" 2>&1
	else
		exec "$PROG" run -d "$CORE_HOME" -c "$PROFILE_PATH" >> "$CORE_LOG_PATH" 2>&1
	fi
fi

"$SH_DIR/timestamp.sh" < "$FIFO" >> "$CORE_LOG_PATH" &
READER_PID=$!

if [ "$CORE_HOME" = "$RUN_DIR" ]; then
	"$PROG" run -d "$CORE_HOME" > "$FIFO" 2>&1 &
else
	"$PROG" run -d "$CORE_HOME" -c "$PROFILE_PATH" > "$FIFO" 2>&1 &
fi
CORE_PID=$!

status=0
while kill -0 "$CORE_PID" 2>/dev/null; do
	wait "$CORE_PID"
	status=$?
done
wait "$READER_PID" 2>/dev/null
exit "$status"
