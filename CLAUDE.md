# breizhwatch – Garmin Connect IQ Watchface

## Project goal
Watch face for Garmin Forerunner 255 displaying km run over the **last 7 rolling days** (not the calendar week that resets every Monday).

---

## Garmin Connect IQ development environment

### The language: Monkey C
- Syntax close to Java/JavaScript, optionally typed
- Files use the `.mc` extension (Monkey C)
- Compiled to run on Garmin watches via the **Connect IQ Virtual Machine**
- Basic types: `Number`, `Long`, `Float`, `Double`, `String`, `Boolean`, `Array`, `Dictionary`
- Anything can be `null` → always check before using
- Exception handling is optional but available with `try/catch`

### SDK and tools
- **Connect IQ SDK**: install via Garmin's SDK Manager
- **VS Code extension**: `Monkey C` (by Garmin) — build, simulate, debug
- **Simulator**: `Monkey C: Run No Device` in VS Code to test without a watch
- **monkey.jungle**: project config file (equivalent of a Makefile/package.json)
- **manifest.xml**: app metadata (id, type, permissions, target devices)

### Project structure
```
breizhwatch/
├── manifest.xml              # App metadata: id, permissions, devices
├── monkey.jungle             # Build config
├── source/
│   ├── breizhwatchApp.mc     # Entry point (AppBase) + onSettingsChanged
│   ├── breizhwatchView.mc    # Display logic (WatchFace) → main coding happens here
│   └── breizhwatchBackground.mc  # Drawable for background color
└── resources/
    ├── layouts/layout.xml    # UI element positions (labels, drawables)
    ├── settings/
    │   ├── properties.xml    # Default values for settings
    │   └── settings.xml      # Settings UI in the Garmin Connect app
    └── strings/strings.xml   # Localized strings
```

---

## WatchFace lifecycle

```
initialize()    → constructor, called once
onLayout(dc)    → loads the XML layout, called once
onShow()        → watch face is in the foreground
onUpdate(dc)    → display update (~1/min in sleep mode, more often when active)
onHide()        → watch face goes to background
onEnterSleep()  → watch enters low-power mode
onExitSleep()   → watch wakes up
```

**The only place to draw/update the UI = `onUpdate(dc)`.**

---

## Key APIs used in this project

### `Toybox.System`
```monkey-c
var clockTime = System.getClockTime();
clockTime.hour   // 0-23
clockTime.min    // 0-59
```

### `Toybox.ActivityMonitor`
No special permission required for `getHistory()` on SDK 5.x+ (the `UserActivityHistory` permission was removed in recent SDK versions).

```monkey-c
// Current day activity
var info = ActivityMonitor.getInfo();
info.distance   // distance in centimeters (Long)

// Previous days history (most recent to oldest)
// Returns an Array of ActivityMonitor.Info
var history = ActivityMonitor.getHistory();
history[0].distance  // yesterday, in centimeters
history[1].distance  // day before yesterday, etc.
```

**Conversion:** centimeters → km: `distance / 100000.0`

### `Toybox.WatchUi`
- `WatchUi.requestUpdate()` → forces a call to `onUpdate`
- `View.findDrawableById("LabelId")` → fetches an element from the XML layout

### `Toybox.Application.Properties`
```monkey-c
Application.Properties.getValue("MyKey")  // reads a user setting
```

---

## XML Layout

UI elements are declared in `resources/layouts/layout.xml`.

```xml
<label id="MyLabel"
       x="center"          <!-- X position: px value or "center" -->
       y="130"             <!-- Y position in px from top -->
       font="Graphics.FONT_MEDIUM"
       justification="Graphics.TEXT_JUSTIFY_CENTER"
       color="Graphics.COLOR_WHITE" />
```

The **Forerunner 255 screen is circular, 260×260 px**. Center = (130, 130).

To retrieve the label in code:
```monkey-c
var label = View.findDrawableById("MyLabel") as Text;
label.setText("42.0 km");
label.setColor(Graphics.COLOR_WHITE);
```

---

## Permissions in manifest.xml

No permission needed for `ActivityMonitor.getHistory()` on SDK 5.x+. Use `Monkey C: Edit Permissions` from VS Code command palette to add permissions — do NOT edit `manifest.xml` manually, VS Code will overwrite it.

---

## Implementation plan (7 rolling days)

### Step 1 — Permission
Add `UserActivityHistory` to `manifest.xml`.

### Step 2 — Layout
Add a `KmLabel` label to `layout.xml`, positioned below the time.

### Step 3 — Calculation in `onUpdate`
```
total = today's distance (getInfo().distance)
      + sum of previous 6 days (getHistory()[0..5].distance)
km = total / 100000.0
```

### Step 4 — Display
```monkey-c
var kmLabel = View.findDrawableById("KmLabel") as Text;
kmLabel.setText(km.format("%.1f") + " km");
```

---

## Useful VS Code commands (`Cmd+Shift+P`)

| Command | Action |
|---|---|
| `Monkey C: Build Current Project` | Compile |
| `Monkey C: Run No Device` | Simulator (select FR255) |
| `Monkey C: Edit Application` | Edit manifest attributes |
| `Monkey C: Edit Permissions` | Manage permissions |
| `Monkey C: Set Products` | Target specific devices |

---

## Important gotchas

- **Always null-check** before accessing any ActivityMonitor property
- `getHistory()` may return fewer than 6 entries if the watch was recently reset
- Distance is in **centimeters**, not meters
- The simulator does not simulate activity history → test on a real watch to validate km values
- `Application.Properties` replaces the old `getProperty()` (deprecated since SDK 3.1)
