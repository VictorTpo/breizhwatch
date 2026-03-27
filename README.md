# breizhwatch

A Garmin Forerunner 255 watch face focused on running and cycling metrics.

  <img src="assets/screenshot_v0_4.png" width="260" />

## Display

```
  [run icon]  14.5   |   30.0  [bike icon]
                  16:54
                  27/03
  [bat icon]       |       [heart icon]
                              80
```

### Top area
| Position | Icon | Value | Description |
|---|---|---|---|
| Top-left | run | e.g. `14.5` | Rolling 7-day running km |
| Top-right | bike | e.g. `30.0` | Current week cycling km |

### Center
- **Hour** — large, cyan (`#00E5FF`)
- **Minutes** — medium, cyan (`#00E5FF`)
- **Date** — `DD/MM` format
- **Trophy** — appears above the time if a run was recorded today or yesterday

### Bottom area
| Position | Icon | Value | Description |
|---|---|---|---|
| Bottom-left | battery | — | Battery level |
| Bottom-right | heart | e.g. `80` | Last known BPM |

### Tick ring (60 ticks, one per minute position)
Each tick corresponds to a clock minute mark. Four zones are colored by stat:

| Zone | Minutes | Data | Direction |
|---|---|---|---|
| Top-right | 1 → 15 | Weekly cycling km (goal: 46.2 km) | 15 → 1 |
| Bottom-right | 16 → 29 | BPM | 29 → 16 |
| Bottom-left | 31 → 44 | Battery | 31 → 44 |
| Top-left | 45 → 59 | Rolling 7-day running km (goal: 21 km) | 45 → 59 |

Ticks at 12h (0) and 6h (30) are not drawn.

**BPM colors:** red (<50), green (50–80), yellow (>80)
**Battery colors:** red (≤10%), yellow (≤20%), green (>20%)
**Run/bike ticks:** dark blue → cyan gradient

### Session arcs (inside the tick ring)
- **Top-left** (9h → 12h): up to 3 running sessions this week
- **Top-right** (12h → 3h): up to 6 cycling sessions this week

### Status icons (bottom-center, conditional)
- Phone disconnected → phone cancel icon
- Do Not Disturb active → DnD icon

## Goals
| Metric | Goal |
|---|---|
| Rolling 7-day running | 21 km |
| Weekly cycling km | 46.2 km |
| Weekly running sessions | 3 |
| Weekly cycling sessions | 6 |

## Target device

Garmin Forerunner 255 — 260×260px circular display, center (130, 130).
