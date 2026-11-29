#!/usr/bin/env python3
"""Generate the Lovelace dashboard rendered for the Kindle (landscape, e-ink).

Edit the CONFIG section, run `python3 make_dashboard.py`, and paste the
resulting dashboard.yaml into a new dashboard (raw configuration editor) or save
it as a YAML-mode dashboard. Requires the `eink` theme and, to hide the header
and sidebar, the kiosk-mode frontend resource (https://github.com/NemesisRE/kiosk-mode).
"""
import json

# ---------------------------------------------------------------- CONFIG ----
WEATHER = "weather.forecast_home"

# Optional header counters (set to None to hide). Example template sensors are
# in ../templates.yaml.
PEOPLE_HOME = "sensor.people_home"
LIGHTS_ON = "sensor.lights_on"

# 8 tiles fit nicely in a 4x2 grid: (entity, label, icon or None)
TILES = [
    ("person.alice", "Alice", None),
    ("person.bob", "Bob", None),
    ("cover.living_room_blind", "Blind", "mdi:roller-shade"),
    ("sensor.energy_meter", "Energy", "mdi:lightning-bolt"),
    ("light.kitchen", "Kitchen", "mdi:ceiling-light"),
    ("light.desk_lamp", "Desk", "mdi:desk-lamp"),
    ("light.floor_lamp", "Floor", "mdi:lamp"),
    ("light.bedside_lamp", "Bedside", "mdi:lamp-outline"),
]

# Labels. Day/month names and weather conditions; translate as needed.
DAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
MONTHS = ["January", "February", "March", "April", "May", "June", "July",
          "August", "September", "October", "November", "December"]
CONDITIONS = {
    "sunny": "Sunny", "clear-night": "Clear", "partlycloudy": "Partly cloudy",
    "cloudy": "Cloudy", "rainy": "Rain", "pouring": "Heavy rain",
    "lightning": "Thunderstorm", "lightning-rainy": "Thunderstorm",
    "snowy": "Snow", "snowy-rainy": "Sleet", "fog": "Fog", "windy": "Windy",
    "windy-variant": "Windy", "hail": "Hail", "exceptional": "Exceptional",
}
TXT = {"home": "home", "lights": "lights on", "updated": "Updated"}
# ----------------------------------------------------------------------------


def jinja_list(xs):
    return json.dumps(xs, ensure_ascii=False)


counters = ""
if PEOPLE_HOME:
    counters += (f' &nbsp; <ha-icon icon="mdi:account-group"></ha-icon> '
                 f"{{{{ states('{PEOPLE_HOME}') }}}} {TXT['home']}")
if LIGHTS_ON:
    counters += (f' &nbsp; <ha-icon icon="mdi:lightbulb-group"></ha-icon> '
                 f"{{{{ states('{LIGHTS_ON}') }}}} {TXT['lights']}")

HEADER = f"""
{{%- set days = {jinja_list(DAYS)} -%}}
{{%- set months = {jinja_list(MONTHS)} -%}}
{{%- set cond = {json.dumps(CONDITIONS, ensure_ascii=False)} -%}}
{{%- set n = now() -%}}
{{%- set w = states.{WEATHER} -%}}
<h1><img src="/static/icons/favicon-192x192.png" width="44" height="44" align="absmiddle"> {{{{ days[n.weekday()] }}}} {{{{ n.day }}}} {{{{ months[n.month-1] }}}}</h1>
<h2><ha-icon icon="mdi:thermometer"></ha-icon> {{{{ w.attributes.temperature | round(0) | int }}}}° · {{{{ cond.get(w.state, w.state) }}}} · <ha-icon icon="mdi:water-percent"></ha-icon>{{{{ w.attributes.humidity }}}}% · <ha-icon icon="mdi:weather-windy"></ha-icon>{{{{ w.attributes.wind_speed | round(0) | int }}}} {{{{ w.attributes.wind_speed_unit }}}}</h2>
<ha-icon icon="mdi:weather-sunset-up"></ha-icon> {{{{ as_timestamp(states('sensor.sun_next_rising')) | timestamp_custom('%H:%M') }}}} &nbsp; <ha-icon icon="mdi:weather-sunset-down"></ha-icon> {{{{ as_timestamp(states('sensor.sun_next_setting')) | timestamp_custom('%H:%M') }}}}{counters}
""".strip()

FOOTER = (
    f'<ha-icon icon="mdi:update"></ha-icon> {TXT["updated"]} {{{{ now().strftime(\'%H:%M\') }}}}'
    ' &nbsp;·&nbsp; <ha-icon icon="mdi:battery"></ha-icon> Kindle '
    "{{ states('input_number.kindle_battery_level') | int(0) }}%"
    "{%- set p = states.media_player | selectattr('state','eq','playing') | list %}"
    "{% if p %} &nbsp;·&nbsp; <ha-icon icon=\"mdi:play-circle\"></ha-icon> "
    "{{ p[0].name }}: {{ p[0].attributes.media_title | default('—') }}{% endif %}"
)


def tile(entity, name=None, icon=None):
    t = {"type": "tile", "entity": entity, "vertical": False}
    if name:
        t["name"] = name
    if icon:
        t["icon"] = icon
    return t


dashboard = {
    "kiosk_mode": {"kiosk": True},
    "views": [{
        "title": "Home Assistant",
        "path": "kindle",
        "type": "panel",
        "theme": "eink",
        "cards": [{"type": "vertical-stack", "cards": [
            {"type": "markdown", "content": HEADER},
            {"type": "weather-forecast", "entity": WEATHER, "forecast_type": "daily",
             "show_current": False, "show_forecast": True},
            {"type": "grid", "columns": 4, "square": False,
             "cards": [tile(*t) for t in TILES]},
            {"type": "markdown", "content": FOOTER},
        ]}],
    }],
}

# JSON is valid YAML, so this file can be pasted into the raw configuration editor.
with open("dashboard.yaml", "w") as f:
    json.dump(dashboard, f, ensure_ascii=False, indent=2)
print("wrote dashboard.yaml")
