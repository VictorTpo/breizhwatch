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
const GRAY    = 0x333333;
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
    var _iconRun       as Graphics.BitmapReference or Null;
    var _iconRunYellow as Graphics.BitmapReference or Null;
    var _iconArrowRange as Graphics.BitmapReference or Null;
    var _iconBattery     as Graphics.BitmapReference or Null;
    var _iconPhoneCancel as Graphics.BitmapReference or Null;
    var _iconDnd         as Graphics.BitmapReference or Null;
    var _iconTrophy       as Graphics.BitmapReference or Null;
    var _iconTrophyYellow as Graphics.BitmapReference or Null;

    function initialize() {
        WatchFace.initialize();
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.WatchFace(dc));
        _iconHeart      = WatchUi.loadResource(Rez.Drawables.IconHeart)      as Graphics.BitmapReference;
        _iconRun       = WatchUi.loadResource(Rez.Drawables.IconRun)       as Graphics.BitmapReference;
        _iconRunYellow = WatchUi.loadResource(Rez.Drawables.IconRunYellow) as Graphics.BitmapReference;
        _iconArrowRange = WatchUi.loadResource(Rez.Drawables.IconArrowRange) as Graphics.BitmapReference;
        _iconBattery     = WatchUi.loadResource(Rez.Drawables.IconBattery)     as Graphics.BitmapReference;
        _iconPhoneCancel = WatchUi.loadResource(Rez.Drawables.IconPhoneCancel) as Graphics.BitmapReference;
        _iconDnd         = WatchUi.loadResource(Rez.Drawables.IconDnd)         as Graphics.BitmapReference;
        _iconTrophy       = WatchUi.loadResource(Rez.Drawables.IconTrophy)       as Graphics.BitmapReference;
        _iconTrophyYellow = WatchUi.loadResource(Rez.Drawables.IconTrophyYellow) as Graphics.BitmapReference;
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

        var todayStart     = now.subtract(new Time.Duration(today.hour * 3600 + today.min * 60 + today.sec));
        var yesterdayStart = todayStart.subtract(new Time.Duration(24 * 3600));

        var rollingMeters        = 0.0;
        var weeklyRunningSessions = 0;
        var weeklyBikeMeters     = 0.0;
        var weeklyBikeSessions   = 0;
        var hasRecentRun  = false;
        var hasRecentBike = false;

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
                        if (startTime.compare(yesterdayStart) >= 0) {
                            hasRecentRun = true;
                        }
                    } else if (act.type == Activity.SPORT_CYCLING) {
                        if (startTime.compare(weekStart) >= 0) {
                            weeklyBikeMeters += dist;
                            weeklyBikeSessions++;
                        }
                        if (startTime.compare(yesterdayStart) >= 0) {
                            hasRecentBike = true;
                        }
                    }
                }
                act = ahIter.next();
            }
        }

        var rollingKm    = rollingMeters    / 1000.0;
        var weeklyBikeKm = weeklyBikeMeters / 1000.0;
        var runLabel = View.findDrawableById("RunningKmRollingLabel") as Text;
        runLabel.setColor(hasRecentRun ? YELLOW : Graphics.COLOR_WHITE);
        runLabel.setText(rollingKm.format("%.1f"));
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
        if (hasRecentRun && hasRecentBike && _iconTrophyYellow != null) {
            dc.drawBitmap(112, 51, _iconTrophyYellow);
        } else if (hasRecentRun && _iconTrophy != null) {
            dc.drawBitmap(112, 51, _iconTrophy);
        }
        if (hasRecentRun && _iconRunYellow != null) { dc.drawBitmap(53, 55, _iconRunYellow); }
        else if (_iconRun != null)                  { dc.drawBitmap(53, 55, _iconRun);       }
        if (_iconArrowRange != null) { dc.drawBitmap(187, 55, _iconArrowRange); }
        if (_iconHeart   != null) { dc.drawBitmap(187, 185, _iconHeart);   }
        if (_iconBattery != null) { dc.drawBitmap(53,  185, _iconBattery); }

        // Phone icon at 12h — only if disconnected
        var settings = System.getDeviceSettings();
        if (!settings.phoneConnected && _iconPhoneCancel != null) { dc.drawBitmap(118, 215, _iconPhoneCancel); }
        if (settings.doNotDisturb && _iconDnd != null) { dc.drawBitmap(118, 238, _iconDnd); }



        var cx = 130;
        var cy = 130;

        // Stats
        var bikeProg        = weeklyBikeKm / GOAL_BIKE_KM;
        if (bikeProg > 1.0) { bikeProg = 1.0; }
        var bikeFilledTicks = (bikeProg * 15.0).toNumber();

        var rollingProg      = rollingKm / GOAL_KM;
        if (rollingProg > 1.0) { rollingProg = 1.0; }
        var runFilledTicks   = (rollingProg * 15.0).toNumber();

        var batPct   = System.getSystemStats().battery;
        var batProg  = batPct / 100.0;
        var batFilled = (batProg * 14.0).toNumber();
        var batColor;
        if (batPct <= 10)      { batColor = RED; }
        else if (batPct <= 20) { batColor = YELLOW; }
        else                   { batColor = GREEN; }

        var bpmProg   = bpmInt / 200.0;
        if (bpmProg > 1.0) { bpmProg = 1.0; }
        var bpmFilled = (bpmProg * 14.0).toNumber();
        var bpmColor;
        if (bpmInt < 50)       { bpmColor = RED; }
        else if (bpmInt <= 80) { bpmColor = GREEN; }
        else                   { bpmColor = YELLOW; }

        // 60 ticks cadran, 1 par minute (pas de 6°, 90°=12h)
        // i=0 (12h) et i=30 (6h) non dessinés
        dc.setPenWidth(4);
        for (var i = 0; i < 60; i++) {
            if (i == 0 || i == 30) { continue; }

            var angleDeg = 90 - i * 6;
            var angleRad = angleDeg * Math.PI / 180.0;
            var cosA = Math.cos(angleRad);
            var sinA = Math.sin(angleRad);
            var x1 = (cx + 120.0 * cosA).toNumber();
            var y1 = (cy - 120.0 * sinA).toNumber();
            var x2 = (cx + 128.0 * cosA).toNumber();
            var y2 = (cy - 128.0 * sinA).toNumber();

            var tickColor = GRAY;
            // min 1-15 : weekly bike (remplit de 15 vers 1), dégradé dark blue → cyan
            if (i >= 1 && i <= 15) {
                if (i > 15 - bikeFilledTicks) {
                    var t = (15.0 - i.toFloat()) / 14.0;
                    var r = 0;
                    var g = (0xE5 * t).toNumber();
                    var b = (0xAA + (0x55 * t)).toNumber();
                    tickColor = (r << 16) | (g << 8) | b;
                }
            }
            // min 16-29 : BPM (remplit de 29 vers 16)
            if (i >= 16 && i <= 29) {
                if ((29 - i) < bpmFilled) { tickColor = bpmColor; }
            }
            // min 31-44 : batterie (remplit de 31 vers 44)
            if (i >= 31 && i <= 44) {
                if ((i - 31) < batFilled) { tickColor = batColor; }
            }
            // min 45-59 : rolling run (remplit de 45 vers 59), dégradé dark blue → cyan
            if (i >= 45 && i <= 59) {
                if ((i - 45) < runFilledTicks) {
                    var t = (i - 45).toFloat() / 14.0;
                    var r = 0;
                    var g = (0xE5 * t).toNumber();
                    var b = (0xAA + (0x55 * t)).toNumber();
                    tickColor = (r << 16) | (g << 8) | b;
                }
            }

            dc.setColor(tickColor, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x1, y1, x2, y2);
        }

        // Arc sessions running — 3 segments (180°→96°, r=112, pen=10)
        var runSessions = weeklyRunningSessions;
        if (runSessions > 3) { runSessions = 3; }
        var runSpan   = 84.0;
        var runSlot   = runSpan / 3.0;
        dc.setPenWidth(10);
        for (var s = 0; s < 3; s++) {
            var segStart = (180.0 - s.toFloat() * runSlot).toNumber();
            var segEnd   = (180.0 - (s.toFloat() + 1.0) * runSlot + 1.0).toNumber();
            dc.setColor(s < runSessions ? DARK_BLUE : GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, 113, Graphics.ARC_CLOCKWISE, segStart, segEnd);
        }

        // Arc sessions bike — 6 segments (0°→84°, r=112, pen=10)
        var bikeSessions = weeklyBikeSessions;
        if (bikeSessions > GOAL_BIKE_SESSIONS) { bikeSessions = GOAL_BIKE_SESSIONS; }
        var bikeSlot = 84.0 / GOAL_BIKE_SESSIONS.toFloat();
        dc.setPenWidth(10);
        for (var s = 0; s < GOAL_BIKE_SESSIONS; s++) {
            var segStart = (s.toFloat() * bikeSlot).toNumber();
            var segEnd   = ((s.toFloat() + 1.0) * bikeSlot - 1.0).toNumber();
            dc.setColor(s < bikeSessions ? DARK_BLUE : GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, 112, Graphics.ARC_COUNTER_CLOCKWISE, segStart, segEnd);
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
