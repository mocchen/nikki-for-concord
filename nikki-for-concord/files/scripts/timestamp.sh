#!/bin/sh

if awk 'BEGIN { exit (length(strftime("%Y")) == 0) }' > /dev/null 2>&1; then
	exec awk '{ print strftime("[%Y-%m-%d %H:%M:%S]"), $0; fflush() }'
fi

if command -v ts > /dev/null 2>&1; then
	exec ts '[%Y-%m-%d %H:%M:%S]'
fi

while IFS= read -r line || [ -n "$line" ]; do
	printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$line"
done
