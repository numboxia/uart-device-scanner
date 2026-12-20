#!/usr/bin/bash 

INTERFACE_MODE=""
JOB=""
PORT=""
BAUD_RATE=""
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="${LOG_FILE:-$PROJECT_DIR/../logs/scanner.log}"

log_msg() {
	mkdir -p "$(dirname "$LOG_FILE")"
	printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" >> "$LOG_FILE"
}

source "$PROJECT_DIR/stty.sh"
source "$PROJECT_DIR/cli.sh"
source "$PROJECT_DIR/tui.sh"
source "$PROJECT_DIR/gui.sh"


parameter_check(){
	if [ $# -eq 0 ]
	then
		echo "Error: No parameters given" >&2
	exit 1
	fi

	while [ $# -gt 0 ]; do
		case "$1" in
			-cli | -tui | -gui) 
				INTERFACE_MODE=${1#-}
				shift;;
			-scan | -info | -add_cron | -delete_cron)
				JOB=${1#-}
				shift;;
			--port) 
				if [[ -z "${2:-}" || "$2" == -* ]]; then
					echo "Error: Invalid port (example: --port /dev/ttyUSB0)" >&2
					exit 1
				fi
				PORT="$2"
				shift 2;;
			--baud)
				if [[ -z "${2:-}" || ! "$2" =~ ^[0-9]+$ ]]; then
					echo "Error: A numerical value is needed for $1 (example: --baud 115200)" >&2
					exit 1
				fi
				BAUD_RATE="$2"
				shift 2;;
			*)
			    echo "Error: Specify -cli, -tui, or -gui." >&2
				log_msg "Error: Specify -cli, -tui, or -gui."
				exit 1;;
		esac
	done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	parameter_check "$@"

	case "$INTERFACE_MODE" in
		cli) navigate_cli ;;
		tui) navigate_tui ;;
		gui) navigate_gui ;;
		*) echo "Error: Specify -cli, -tui, or -gui." >&2; exit 1 ;;
	esac
fi




