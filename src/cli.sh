navigate_cli(){
	case "$JOB" in 
		scan) 
			ls /dev/ttyUSB* /dev/ttyACM* 2> /dev/null;;
		info)
			#! burada stty çağrıları yapılacak.
			;;
		add_cron)
			(crontab -l 2> /dev/null ; echo "*/1 * * * * $PROJECT_DIR/device_scanner.sh -cli -scan") | crontab - ;;
		delete_cron)
			crontab -l 2> /dev/null | grep -v "device_scanner.sh" | crontab - ;;
	esac
}
