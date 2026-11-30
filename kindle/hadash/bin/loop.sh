#!/bin/sh
# Main loop: fetch PNG from HA add-on and draw it full-screen.
DIR=/mnt/us/extensions/hadash
. $DIR/bin/hadash.conf.sh
LOG=$DIR/log.txt
IMG=$DIR/dash.png
TMP=$DIR/dash.tmp
echo $$ > $DIR/loop.pid
log() { echo "$(date '+%F %T') $*" >> $LOG; }
# keep log small
[ -f $LOG ] && [ $(wc -c < $LOG) -gt 200000 ] && tail -c 50000 $LOG > $LOG.1 && mv $LOG.1 $LOG

lipc-set-prop com.lab126.powerd preventScreenSaver 1
hide_bar() { lipc-set-prop com.lab126.pillow disableEnablePillow disable 2>/dev/null; }
hide_bar
is_night() {
	[ -z "$NIGHT_START" ] && return 1
	h=$(date +%H); h=${h#0}
	if [ $NIGHT_START -gt $NIGHT_END ]; then [ $h -ge $NIGHT_START ] || [ $h -lt $NIGHT_END ]
	else [ $h -ge $NIGHT_START ] && [ $h -lt $NIGHT_END ]; fi
}
wait_wifi() {
	i=0; while [ $i -lt 60 ] && [ "$(lipc-get-prop com.lab126.wifid cmState 2>/dev/null)" != CONNECTED ]; do sleep 2; i=$((i+2)); done
}
can_suspend() {
	[ "$SUSPEND" = 1 ] && [ ! -f $DIR/nosuspend ] && [ "$(lipc-get-prop com.lab126.powerd isCharging 2>/dev/null)" != 1 ]
}
# deep sleep for $1 s using the PMIC RTC alarm; falls back to plain sleep if suspend fails
deep_sleep() {
	t0=$(date +%s)
	rtcwake -d /dev/rtc1 -m no -s $1 >/dev/null 2>&1
	echo mem > /sys/power/state 2>/dev/null
	el=$(( $(date +%s) - t0 ))
	if [ $el -lt $(( $1 - 5 )) ]; then
		log "suspend failed after ${el}s, plain sleep"
		sleep $(( $1 - el ))
	fi
}
# true if we rebooted for recovery in the last 6 h (avoids reboot loops when HA is down)
rebooted_recently() {
	last=$(cat $DIR/reboot.last 2>/dev/null)
	[ -n "$last" ] && [ $(( $(date +%s) - last )) -lt 21600 ]
}
secs_to_night_end() {
	set -- $(date '+%H %M %S')
	now=$(( ${1#0}*3600 + ${2#0}*60 + ${3#0} ))
	echo $(( (NIGHT_END*3600 - now + 86400) % 86400 ))
}
night_mode() {
	log "night: wifi off"
	eips 1 62 "  Night mode - back at $(printf %02d $NIGHT_END):00  "
	lipc-set-prop com.lab126.cmd wirelessEnable 0
	# "Refresh now" during the night ends night mode early
	while is_night && [ ! -f $DIR/refresh.now ]; do
		if can_suspend; then
			d=$(secs_to_night_end); [ $d -gt 3600 ] && d=3600; [ $d -lt 30 ] && d=30
			deep_sleep $d
		else
			sleep 60
		fi
	done
	lipc-set-prop com.lab126.cmd wirelessEnable 1
	log "night: wifi on"
	# wait up to 60s for WiFi to reconnect
	wait_wifi
	n=0  # force a full clear on the first morning draw
}
n=0
fails=0
while true; do
	is_night && night_mode
	[ -n "$FRONTLIGHT" ] && lipc-set-prop com.lab126.powerd flIntensity $FRONTLIGHT 2>/dev/null
	[ -f $DIR/refresh.now ] && rm -f $DIR/refresh.now
	bat=$(lipc-get-prop com.lab126.powerd battLevel 2>/dev/null)
	chg=$(lipc-get-prop com.lab126.powerd isCharging 2>/dev/null)
	[ "$chg" = "1" ] && chg=true || chg=false
	if curl -s -f -m 90 -o $TMP "${IMAGE_URL}?batteryLevel=${bat:-0}&isCharging=${chg}"; then
		hide_bar
		mv -f $TMP $IMG
		[ -n "$BATTERY_WEBHOOK" ] && curl -s -m 15 -X POST -H 'Content-Type: application/json' -d "{\"batteryLevel\": ${bat:-0}, \"isCharging\": ${chg}}" "$BATTERY_WEBHOOK" >/dev/null
		n=$((n+1)); fails=0
		if [ $((n % FULL_CLEAR_EVERY)) -eq 1 ]; then eips -c; sleep 1; eips -c; fi
		eips -f -g $IMG
	else
		fails=$((fails+1))
		log "fetch failed ($fails) wifi=$(lipc-get-prop com.lab126.wifid cmState 2>/dev/null)"
		eips 1 62 "  HA offline $(date '+%H:%M') - retry  "
		# WiFi can come back wedged after night mode (it also blocks suspend).
		# Escalate: cycle the radio, then reboot (autostart brings us back).
		if [ "${REBOOT_AFTER:-0}" -gt 0 ] && [ $fails -ge $REBOOT_AFTER ] && ! rebooted_recently; then
			log "still failing, rebooting"
			date +%s > $DIR/reboot.last; sync
			reboot; sleep 120
		elif [ $fails -ge 2 ]; then
			log "wifi cycle"
			lipc-set-prop com.lab126.cmd wirelessEnable 0; sleep 5
			lipc-set-prop com.lab126.cmd wirelessEnable 1
			wait_wifi
		fi
	fi
	# sleep in small steps so "Refresh now" works
	i=0
	if can_suspend; then
		while [ $i -lt $AWAKE_GRACE ] && [ ! -f $DIR/refresh.now ]; do sleep 5; i=$((i+5)); done
		if [ ! -f $DIR/refresh.now ]; then deep_sleep $((INTERVAL - AWAKE_GRACE)); wait_wifi; fi
	else
		while [ $i -lt $INTERVAL ] && [ ! -f $DIR/refresh.now ]; do sleep 5; i=$((i+5)); done
	fi
done
