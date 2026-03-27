import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.WatchUi;

// Color palette (tested on FR255 MIP display)
const WHITE   = 0xFFFFFF;
const GRAY    = 0x555555;
const RED     = 0xFF0000;
const YELLOW  = 0xFFAA00;
const GREEN   = 0x00FF00;
const CYAN    = 0x00E5FF;
const BLUE    = 0x0000FF;
const MAGENTA = 0xFF00FF;

const GOAL_KM           = 21.0;
const GOAL_BIKE_KM      = 46.2;
const GOAL_BIKE_SESSIONS = 6;
const DARK_BLUE          = 0x0000AA;

class breizhwatchView extends WatchUi.WatchFace {

    var _iconHeart      as Graphics.BitmapReference or Null;
    var _iconLaps       as Graphics.BitmapReference or Null;
    var _iconArrowRange as Graphics.BitmapReference or Null;
    var _iconBattery     as Graphics.BitmapReference or Null;
    var _iconPhoneCancel as Graphics.BitmapReference or Null;
    var _iconDnd         as Graphics.BitmapReference or Null;

    function initialize() {
        WatchFace.initialize();
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.WatchFace(dc));
        _iconHeart      = WatchUi.loadResource(Rez.Drawables.IconHeart)      as Graphics.BitmapReference;
        _iconLaps       = WatchUi.loadResource(Rez.Drawables.IconLaps)       as Graphics.BitmapReference;
        _iconArrowRange = WatchUi.loadResource(Rez.Drawables.IconArrowRange) as Graphics.BitmapReference;
        _iconBattery     = WatchUi.loadResource(Rez.Drawables.IconBattery)     as Graphics.BitmapReference;
        _iconPhoneCancel = WatchUi.loadResource(Rez.Drawables.IconPhoneCancel) as Graphics.BitmapReference;
        _iconDnd         = WatchUi.loadResource(Rez.Drawables.IconDnd)         as Graphics.BitmapReference;
    }


    // Update the view
    function onUpdate(dc as Dc) as Void {
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        // dayNum: Mon=1 ... Sun=7
        var dayNum = (today.day_of_week == Gregorian.DAY_SUNDAY) ? 7 : today.day_of_week - 1;

        // Time
        var clockTime = System.getClockTime();
        var hours = clockTime.hour;
        if (!System.getDeviceSettings().is24Hour) {
            if (hours == 0) { hours = 12; }
            else if (hours > 12) { hours = hours - 12; }
        }

        (View.findDrawableById("HourLabel")   as Text).setText(hours.toString());
        (View.findDrawableById("MinuteLabel") as Text).setText(clockTime.min.format("%02d"));


        // Running-only distances via UserProfile.getUserActivityHistory()
        var now          = Time.now();
        var sevenDaysAgo = now.subtract(new Time.Duration(7 * 24 * 3600));
        var weekStart    = now.subtract(new Time.Duration((dayNum - 1) * 24 * 3600));

        var rollingMeters        = 0.0;
        var weeklyRunningSessions = 0;
        var weeklyBikeMeters     = 0.0;
        var weeklyBikeSessions   = 0;

        var ahIter = UserProfile.getUserActivityHistory();
        if (ahIter != null) {
            var act = ahIter.next();
            while (act != null) {
                var startTime = act.startTime;
                var dist = act.distance;
                if (startTime != null && dist != null) {
                    if (act.type == Activity.SPORT_RUNNING) {
                        if (startTime.compare(sevenDaysAgo) >= 0) {
                            rollingMeters += dist;
                        }
                        if (startTime.compare(weekStart) >= 0) {
                            weeklyRunningSessions++;
                        }
                    } else if (act.type == Activity.SPORT_CYCLING) {
                        if (startTime.compare(weekStart) >= 0) {
                            weeklyBikeMeters += dist;
                            weeklyBikeSessions++;
                        }
                    }
                }
                act = ahIter.next();
            }
        }

        var rollingKm    = rollingMeters    / 1000.0;
        var weeklyBikeKm = weeklyBikeMeters / 1000.0;
        (View.findDrawableById("RunningKmRollingLabel") as Text).setText(rollingKm.format("%.1f"));
        (View.findDrawableById("BikingKmWeeklyLabel") as Text).setText(weeklyBikeKm.format("%.1f"));

        // BPM
        var bpmInt = 0;
        var hrIter = ActivityMonitor.getHeartRateHistory(1, false);
        if (hrIter != null) {
            var hrSample = hrIter.next();
            if (hrSample != null && hrSample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                bpmInt = hrSample.heartRate;
            }
        }
        var bpmStr = bpmInt > 0 ? bpmInt.toString() : "--";
        (View.findDrawableById("BpmLabel") as Text).setText(bpmStr);

        // Date
        var dateStr = today.day.format("%02d") + "/" + today.month.format("%02d");
        (View.findDrawableById("DateLabel") as Text).setText(dateStr);

        // Draw labels from layout
        View.onUpdate(dc);

        // Icons at fixed outer positions, text grows inward
        if (_iconLaps       != null) { dc.drawBitmap(50,  55, _iconLaps);       }
        if (_iconArrowRange != null) { dc.drawBitmap(190, 55, _iconArrowRange); }
        if (_iconHeart   != null) { dc.drawBitmap(190, 185, _iconHeart);   }
        if (_iconBattery != null) { dc.drawBitmap(50,  185, _iconBattery); }

        // Phone icon at 12h — only if disconnected
        var settings = System.getDeviceSettings();
        if (!settings.phoneConnected && _iconPhoneCancel != null) { dc.drawBitmap(118, 215, _iconPhoneCancel); }
        if (settings.doNotDisturb && _iconDnd != null) { dc.drawBitmap(118, 238, _iconDnd); }



        // Arc gauge — top-left: trois arcs superposés, 9h→~2h (180°→100°)
        var rollingProg = rollingKm / GOAL_KM;
        if (rollingProg > 1.0) { rollingProg = 1.0; }

        var cx      = 130;
        var cy      = 130;
        var radius  = 125;
        var tlStart = 180;
        var tlEnd   = 95;
        var tlSpan  = 85;

        // Cyan — distance glissante 7j, 10 segments (r=122, pen=8)
        var rollSegments = (rollingProg * 10.0).toNumber();
        if (rollSegments > 10) { rollSegments = 10; }
        var rSlotDeg = tlSpan.toFloat() / 10.0;
        dc.setPenWidth(8);
        for (var s = 0; s < 10; s++) {
            var segStart = (tlStart.toFloat() - s.toFloat() * rSlotDeg).toNumber();
            var segEnd   = (tlStart.toFloat() - (s.toFloat() + 1.0) * rSlotDeg + 1.0).toNumber();
            dc.setColor(s < rollSegments ? MAGENTA : GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, 122, Graphics.ARC_CLOCKWISE, segStart, segEnd);
        }

        // Bleu foncé — sessions running semaine, 3 segments (r=112, pen=10)
        var runSessions = weeklyRunningSessions;
        if (runSessions > 3) { runSessions = 3; }
        var wSlotDeg = tlSpan.toFloat() / 3.0;
        dc.setPenWidth(10);
        for (var s = 0; s < 3; s++) {
            var segStart = (tlStart.toFloat() - s.toFloat() * wSlotDeg).toNumber();
            var segEnd   = (tlStart.toFloat() - (s.toFloat() + 1.0) * wSlotDeg + 1.0).toNumber();
            dc.setColor(s < runSessions ? DARK_BLUE : GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, 112, Graphics.ARC_CLOCKWISE, segStart, segEnd);
        }

        // Arc gauge — top-right: miroir du top-left (3h→~2h, 0°→80°)
        var trStart = 0;
        var trEnd   = 85;
        var trSpan  = 85;

        // Magenta — vélo km semaine, 10 segments (r=122, pen=8)
        var bikeProg = weeklyBikeKm / GOAL_BIKE_KM;
        if (bikeProg > 1.0) { bikeProg = 1.0; }
        var bikeSegments = (bikeProg * 10.0).toNumber();
        var bSlotDeg = trSpan.toFloat() / 10.0;
        dc.setPenWidth(8);
        for (var s = 0; s < 10; s++) {
            var segStart = (trStart.toFloat() + s.toFloat() * bSlotDeg).toNumber();
            var segEnd   = (trStart.toFloat() + (s.toFloat() + 1.0) * bSlotDeg - 1.0).toNumber();
            dc.setColor(s < bikeSegments ? MAGENTA : GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, 122, Graphics.ARC_COUNTER_CLOCKWISE, segStart, segEnd);
        }

        // Sessions vélo — 6 segments égaux (r=114, pen=8)
        var bikeSessions = weeklyBikeSessions;
        if (bikeSessions > GOAL_BIKE_SESSIONS) { bikeSessions = GOAL_BIKE_SESSIONS; }
        var slotDeg = trSpan.toFloat() / GOAL_BIKE_SESSIONS.toFloat();
        dc.setPenWidth(8);
        for (var s = 0; s < GOAL_BIKE_SESSIONS; s++) {
            var segStart = (trStart + s.toFloat() * slotDeg).toNumber();
            var segEnd   = (trStart + (s.toFloat() + 1.0) * slotDeg - 1.0).toNumber();
            dc.setColor(s < bikeSessions ? DARK_BLUE : GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, 113, Graphics.ARC_COUNTER_CLOCKWISE, segStart, segEnd);
        }

        // Battery arc — 6h (265°) to 9h (185°), bottom-left quadrant
        var batPct  = System.getSystemStats().battery;
        var batProg = batPct / 100.0;
        var batStart = 265;
        var batEnd   = 190;
        var batSpan  = 75;

        dc.setColor(GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, batStart, batEnd);
        var batFill = batStart - (batProg * batSpan).toNumber();
        if (batFill < batStart) {
            var batColor;
            if (batPct <= 10) {
                batColor = RED;
            } else if (batPct <= 20) {
                batColor = YELLOW;
            } else {
                batColor = GREEN;
            }
            dc.setColor(batColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(4);
            dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, batStart, batFill);
        }

        // BPM arc — bottom-right, 3h (355°) to 6h (275°), max=200bpm
        var bpmProg = bpmInt / 200.0;
        if (bpmProg > 1.0) { bpmProg = 1.0; }
        var bpmStart = 350;
        var bpmEnd   = 275;
        var bpmSpan  = 75;
        dc.setColor(GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, bpmStart, bpmEnd);
        var bpmFill = (bpmEnd + (bpmProg * bpmSpan)).toNumber();
        if (bpmFill > bpmEnd) {
            var bpmColor;
            if (bpmInt <= 70) {
                bpmColor = BLUE;
            } else if (bpmInt <= 100) {
                bpmColor = MAGENTA;
            } else {
                bpmColor = RED;
            }
            dc.setColor(bpmColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(4);
            dc.drawArc(cx, cy, radius, Graphics.ARC_COUNTER_CLOCKWISE, bpmEnd, bpmFill);
        }
    }


    function gradientColor(ratio as Float) as Number {
        var ra; var ga; var ba;
        var rb; var gb; var bb;
        var t;
        // blue → magenta
        ra=0x00; ga=0xE5; ba=0xFF;  // C10 blue
        rb=0xFF; gb=0x00; bb=0xFF;  // C13 magenta
        t = ratio;
        var r = (ra + ((rb - ra) * t)).toNumber();
        var g = (ga + ((gb - ga) * t)).toNumber();
        var b = (ba + ((bb - ba) * t)).toNumber();
        return (r << 16) | (g << 8) | b;
    }

}
