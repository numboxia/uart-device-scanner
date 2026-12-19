#!/usr/bin/bash

# read lines from FD 3 until silence, keeping any trailing prompt without \n
read_port() {
	local timeout="${1:-1}"
	local line="" out=""

	while IFS= read -r -t "$timeout" -u 3 line; do
		out+="${line%$'\r'}"$'\n'
	done
	[[ -n "$line" ]] && out+="${line%$'\r'}"
	printf '%s' "$out"
}

do_info() {
	local port="$PORT"
	local baud="${BAUD_RATE:-115200}"

	if [[ -z "$port" || ! -c "$port" ]]; then
		echo "Error: '$port' is not a valid serial device (example: --port /dev/ttyUSB0)." >&2
		return 1
	fi
	if [[ ! -r "$port" || ! -w "$port" ]]; then
		echo "Error: Permission denied for '$port'." >&2
		echo "Check that '$USER' is in 'dialout' group." >&2
		return 1
	fi

	( # instead of closing FD 3 manually every time info) call finishes in cli.sh, we create a subshell so we can simply just use exit to not break GUI or TUI
		local old_stty="" reply="" user="" pass="" did_login=0

		exec 3<> "$port" || { echo "Error: Could not open '$port'." >&2; exit 1; }
		old_stty="$(stty -g <&3 2>/dev/null || true)"
		trap '[[ -n "$old_stty" ]] && stty "$old_stty" <&3 2>/dev/null; exec 3>&- 3<&-' EXIT

		if ! stty <&3 "$baud" raw -echo cs8 -cstopb -parenb clocal -crtscts -ixon -ixoff min 1 time 0 2>/dev/null; then
			echo "Error: Failed to configure '$port' at $baud baud." >&2
			exit 1
		fi

		printf '\r' >&3
		reply="$(read_port)"
		if [[ -z "$reply" ]]; then
			echo "Error: No response from '$port' at $baud baud." >&2
			exit 1
		fi

		# handle login prompt (asked at runtime, never stored in plaintext)
		if [[ "$reply" =~ [Ll]ogin:[[:space:]]*$ ]]; then
			if [[ "${INTERFACE_MODE:-cli}" != "cli" || ! -t 0 ]]; then
				echo "Error: Board requires login. Run in interactive CLI mode." >&2
				exit 1
			fi
			read -r -p "Board username: " user
			read -r -s -p "Board password: " pass
			echo >&2

			printf '%s\r' "$user" >&3
			reply="$(read_port 2)"
			if [[ "$reply" =~ [Pp]assword:[[:space:]]*$ ]]; then
				printf '%s\r' "$pass" >&3
				reply="$(read_port 3)"
			elif [[ -z "$reply" ]]; then
				echo "Error: Timed out waiting after username on '$port'." >&2
				exit 1
			fi

			if [[ "$reply" =~ [Ll]ogin\ incorrect|[Ll]ogin:[[:space:]]*$ ]]; then
				echo "Error: Login failed on '$port'." >&2
				exit 1
			fi
			did_login=1
		fi

		printf 'uname -s\r' >&3
		reply="$(read_port 2)"
		if ! printf '%s\n' "$reply" | tr '\r' '\n' | LC_ALL=C sed $'s|\x1b\\[[0-9;?]*[ -/]*[@-~]||g' | grep -q '^Linux$'; then
			echo "Error: No Linux shell detected on '$port' (non-Linux device or wrong baud rate)." >&2
			exit 1
		fi

		# 6. Collect and print system info
		printf 'grep PRETTY_NAME /etc/os-release; uname -srm; hostname; whoami; free -h; df -h -x tmpfs -x devtmpfs; lsblk -o NAME,SIZE,TYPE,MOUNTPOINT\r' >&3
		read_port 2 | tr '\r' '\n' | LC_ALL=C sed $'s|\x1b\\[[0-9;?]*[ -/]*[@-~]||g'
		echo

		[[ "$did_login" -eq 1 ]] && printf 'exit\r' >&3
	)
}
