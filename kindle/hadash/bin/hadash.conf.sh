# HA Dashboard settings — edit before copying to the Kindle.
# Use your Home Assistant IP: the Kindle usually can't resolve *.local names.
HA_HOST="192.168.1.10"
IMAGE_URL="http://${HA_HOST}:5000/"          # kindle-screensaver add-on
BATTERY_WEBHOOK="http://${HA_HOST}:8123/api/webhook/set_kindle_battery_level"
INTERVAL=300            # seconds between refreshes
FULL_CLEAR_EVERY=12     # full black/white clear every N refreshes (removes ghosting)
NIGHT_START=23          # hour: WiFi off, no refresh (empty = disabled)
NIGHT_END=7             # hour: WiFi back on
SUSPEND=1               # deep sleep between refreshes (skipped while charging or if file ../nosuspend exists)
AWAKE_GRACE=20          # seconds awake after each refresh (SSH / Refresh now window)
REBOOT_AFTER=6          # reboot after N failed fetches in a row, max once per 6 h (0 = never)
FRONTLIGHT=0           # front light level 0-24 (0 = off; saves battery)
# The Kindle's own timezone setting is often broken under the jailbreak; the UTC
# clock is fine, so set a POSIX TZ string here. Example: Central Europe.
export TZ="CET-1CEST,M3.5.0,M10.5.0/3"
