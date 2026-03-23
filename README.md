# breizhwatch

A Garmin Forerunner 255 watch face focused on running metrics.

## Display

```
  [laps icon]  14.2     |     21.0  [arrow-range icon]
                   21:10
                   23/03
  [battery icon] 72    |    69  [heart icon]
```

### Top area
| Position | Icon | Value | Description |
|---|---|---|---|
| Top-left | ↺ laps | e.g. `14.2` | Rolling 7-day km (today + 6 previous days) |
| Top-right | ↔ arrow-range | e.g. `21.0` | Current calendar week km (resets Monday) |

### Center
- **Hour** — large, cyan (`#00E5FF`)
- **Minutes** — medium, cyan (`#00E5FF`)
- **Date** — `DD/MM` format

### Bottom area
| Position | Icon | Value | Description |
|---|---|---|---|
| Bottom-left | battery | — | Battery level arc |
| Bottom-right | heart | e.g. `69` | Last known BPM |

### Arc gauges
- **Top-left arc** (9h → ~1h30, 20 ticks): rolling 7-day km progress toward a 21 km goal. Gradient: violet → magenta → amber → lime.
- **Top-right arc** (3h → ~1h30, 20 ticks): calendar week km progress toward 21 km. Same gradient.
- **Bottom-left arc**: battery level. Color: red (≤10%), pink (≤25%), lime (>25%).
- **Bottom-right arc**: heart rate. Color: blue (≤70 bpm), lime (≤100 bpm), pink (>100 bpm).

### Status icons (top-center, conditional)
- Phone disconnected → phone cancel icon
- Do Not Disturb active → notifications off icon

## Target device

Garmin Forerunner 255 — 260×260px circular display.

## Development

Built with [Garmin Connect IQ SDK](https://developer.garmin.com/connect-iq/overview/) in Monkey C.

```
Monkey C: Build Current Project   → compile
Monkey C: Run No Device           → simulator (select FR255)
```
