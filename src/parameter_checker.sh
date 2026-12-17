#!/usr/bin/bash 

INTERFACE_MODE=""
JOB=""
PORT=""
BAUD_RATE=""
PROJECT_DIR="/home/ahmetnuman/Documents/Okul_Yedek/Linux_Araclari_ve_Kabuk_Programlama/Proje/uart-device-scanner"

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
				echo "Error: Unknown parameter" >&2
				exit 1;;
		esac
	done
}

navigate_cli(){
	case "$JOB" in 
		scan) 
			ls /dev/ttyUSB* /dev/ttyACM*;;
		info)
			#! burada stty çağrıları yapılacak.
			;;
		add_cron)
			(crontab -l 2> /dev/null ; echo "*/1 * * * * $PROJECT_DIR/src/device_scanner.sh -cli -scan") | crontab - ;;
		delete_cron)
			crontab -l 2> /dev/null | grep -v "device_scanner.sh" | crontab - ;;
	esac
}



