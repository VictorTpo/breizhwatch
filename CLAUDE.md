# breizhwatch – Garmin Connect IQ Watchface

Target device: Garmin Forerunner 255 — 260×260px circular screen, center = (130, 130).

## Gotchas

- **Always null-check** every `ActivityMonitor` property before use
- Distance is in **centimeters** — convert to km with `/ 100000.0`
- The simulator does not simulate activity history → test on a real watch for km values
- **Never edit `manifest.xml` manually** — VS Code will overwrite it. Use `Monkey C: Edit Permissions` instead
- `Application.Properties.getValue("Key")` — `getProperty()` is deprecated since SDK 3.1
- `getHistory()` may return fewer than 6 entries if the watch was recently reset

## VS Code commands (`Cmd+Shift+P`)

| Command | Action |
|---|---|
| `Monkey C: Build Current Project` | Compile |
| `Monkey C: Run No Device` | Simulator (select FR255) |
| `Monkey C: Edit Permissions` | Manage permissions |
