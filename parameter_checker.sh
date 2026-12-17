#!/usr/bin/bash 

INTERFACE_MODE=""
JOB=""
PORT=""
BAUD_RATE=""

parameter_check(){
	if [ $# -eq 0 ]
	then
		echo "Argüman Girilmedi" >&2
	exit 1
	fi

	while [ $# -gt 0 ]; do
		case "$1" in
			-cli | -tui | -gui) 
				INTERFACE_MODE=${1#-}
				shift;;
			-tara | -incele | -cron_ekle | -cron_kaldir)
				JOB=${2#-}
				shift;;
			--port) 
				if [[ -z "$2:-" || "$2" == -* ]]; then
					echo "Hata: $1 için geçersiz port (örnek: --port /dev/ttyUSB0)" >&2
					exit 1
				fi
				PORT="$2"
				shift 2;;
			--baud)
				if [[ -z "$2:-" || ! "$2" =~ ^[0-9]+$ ]]; then
					echo "Hata: $1 için sayısal bir değer gerekir (örnek: --baud 115200" >&2
					exit 1
				fi
				BAUD_RATE="$2"
				shift 2;;
			*)
				echo "Hata: Bilinmeten parametre" >&2
		esac
	done
}


