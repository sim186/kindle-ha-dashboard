# Kindle Home Assistant Dashboard

Turn an old jailbroken Kindle into a low-power, always-on **Home Assistant e-ink
wall display**. Built and tested on a **Kindle Paperwhite 1** (2012) on firmware
5.6.1.1, but the Kindle side works on most jailbroken Kindles that have KUAL.

![Kindle Paperwhite showing the Home Assistant dashboard](docs/images/kindle-dashboard.jpg)

```
┌──────────── Home Assistant ────────────┐          ┌─────── Kindle ───────┐
│ Lovelace dashboard (eink theme, kiosk) │          │ hadash KUAL extension│
│            │                           │  PNG     │  wake (RTC alarm)    │
│ kindle-screensaver add-on ── :5000 ────┼─────────▶│  WiFi → fetch → draw │
│                                        │  battery │  post battery        │
│ webhook automation ◀───────────────────┼──────────│  deep sleep 5 min    │
│ battery-low / offline notifications    │          │  night: WiFi off     │
└────────────────────────────────────────┘          └──────────────────────┘
```

## Features

- **Landscape e-ink dashboard**: date, weather, forecast, 8 tiles, footer. Pure
  black and white, no sidebar or header (kiosk-mode).
- **Low power**: the Kindle deep-sleeps between refreshes using its PMIC RTC
  alarm, so it's awake ~20–30 s every 5 minutes. WiFi off and no refresh at
  night. Front light off.
- **Autostart at boot**, with a 90 s grace period to disable it from KUAL.
- **Phone notifications** when the Kindle needs charging or stops checking in.
  The offline alert stays quiet during night mode.
- Full clear every hour to remove e-ink ghosting; status bar hidden.

## What you need

- A jailbroken Kindle with KUAL and USBNetwork (SSH). For a PW1 on 5.6.1.1, see
  [docs/jailbreak-pw1.md](docs/jailbreak-pw1.md).
- Home Assistant OS/Supervised (for the add-on), with the
  [kindle-screensaver add-on](https://github.com/sibbl/hass-lovelace-kindle-screensaver)
  and the [kiosk-mode](https://github.com/NemesisRE/kiosk-mode) frontend resource.

## Setup

### Home Assistant

1. **Theme**: copy [`homeassistant/themes/eink.yaml`](homeassistant/themes/eink.yaml)
   to `<config>/themes/` and make sure `configuration.yaml` has
   `frontend: themes: !include_dir_merge_named themes`.
2. **Helpers**: add [`helpers.yaml`](homeassistant/helpers.yaml) to your config
   (or create the same three helpers in the UI). Optionally add
   [`templates.yaml`](homeassistant/templates.yaml) for the "people home" and
   "lights on" counters.
3. **Dashboard**: edit the `CONFIG` section of
   [`make_dashboard.py`](homeassistant/dashboard/make_dashboard.py) (your
   weather entity, tiles, labels), run it, and paste `dashboard.yaml` into a new
   dashboard at URL `kindle-dash` (⋮ → Edit → Raw configuration editor). Hide it
   from the sidebar if you like.
4. **Add-on**: add the add-on repository, install **Kindle Screensaver**,
   create a long-lived access token (Profile → Security), and set the options
   from [`addon-options.example.yaml`](homeassistant/addon-options.example.yaml).
   Keep `HA_BATTERY_WEBHOOK` empty (see [Gotchas](#gotchas)). Check
   `http://<ha-ip>:5000/` shows the dashboard image.
5. **Automations**: add the files in
   [`homeassistant/automations/`](homeassistant/automations/) and replace
   `notify.mobile_app_your_phone` with your phone's notify service.
   Bonus: [`extras/device_battery_check.yaml`](homeassistant/automations/extras/device_battery_check.yaml)
   sends a daily report of other battery devices that are low or not responding.

### Kindle

1. Edit [`kindle/hadash/bin/hadash.conf.sh`](kindle/hadash/bin/hadash.conf.sh):
   your HA IP, refresh interval, night hours, timezone.
2. Copy `kindle/hadash` to `extensions/hadash` on the Kindle's USB drive.
3. Open KUAL → **HA Dashboard** → **Start dashboard**.
4. Optional, autostart at boot, over SSH:
   ```sh
   mntroot rw
   cp /mnt/us/extensions/hadash/hadash.upstart.conf /etc/upstart/hadash.conf
   mntroot ro
   ```
   then KUAL → **Enable autostart at boot**.

KUAL menu: Start, Stop (back to the normal Kindle UI), Refresh now,
Enable/Disable autostart.

## Configuration (`hadash.conf.sh`)

| Setting | Default | Meaning |
|---|---|---|
| `INTERVAL` | `300` | Seconds between refreshes |
| `FULL_CLEAR_EVERY` | `12` | Full black/white flash every N refreshes |
| `NIGHT_START` / `NIGHT_END` | `23` / `7` | Night hours: WiFi off, no refresh. Empty `NIGHT_START` disables it |
| `SUSPEND` | `1` | Deep sleep between refreshes |
| `AWAKE_GRACE` | `20` | Seconds to stay awake after each refresh |
| `REBOOT_AFTER` | `6` | After 2 failed fetches the WiFi radio is cycled; after N the Kindle reboots (max once per 6 h). `0` = never reboot |
| `FRONTLIGHT` | `0` | Front light level 0–24 |
| `TZ` | Central Europe | POSIX timezone string (the Kindle's own TZ is often wrong) |

## Maintenance

With deep sleep on, the Kindle is only reachable over SSH for ~20 s after each
refresh. To work on it:

- **Plug in USB power**: it doesn't suspend while charging, or
- `touch /mnt/us/extensions/hadash/nosuspend` during an awake window, and
  delete it when done.

"Refresh now" needs the Kindle awake: press the power button first.
`log.txt` in the extension folder records fetch failures and night-mode changes.

## Gotchas

- **Add-on battery webhook**: if `HA_BATTERY_WEBHOOK` is set, the add-on posts
  the last known battery on its own schedule, so HA always thinks the Kindle is
  alive. The Kindle posts its battery itself, so leave it empty.
- **Rotation**: the add-on swaps width and height when `ROTATION` is 90/270.
  For landscape on a 1024×758 panel, set width 758, height 1024. If the image is
  upside down, use 270.
- **Theme**: set the theme on the view (`theme: eink`). The add-on's `HA_THEME`
  alone is overridden by the token user's profile theme.
- **Labels**: tile states and forecast day names follow the language of the
  user who owns the token. Create a dedicated HA user in your language for the
  add-on if you want them translated.
- **Kindle quirks**: BusyBox has no `nohup`/`timeout` (use `setsid`), and the
  Kindle firewall drops ping. Edit system files only between `mntroot rw` and
  `mntroot ro`.
- **Clock**: under the jailbreak the Kindle's local time can be wildly off while
  UTC is fine. That's why the config sets `TZ`.

## Credits

- [sibbl/hass-lovelace-kindle-screensaver](https://github.com/sibbl/hass-lovelace-kindle-screensaver)
  renders the dashboard.
- [NemesisRE/kiosk-mode](https://github.com/NemesisRE/kiosk-mode)
- The MobileRead community (NiLuJe, KindleModding and others) for the jailbreak,
  KUAL, MRPI and USBNetwork.
- Inspired by [pascalw/kindle-dash](https://github.com/pascalw/kindle-dash) and
  [the-louie/paperboard](https://github.com/the-louie/paperboard).

## License

MIT
