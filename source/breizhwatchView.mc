import Toybox.ActivityMonitor;
import Toybox.Math;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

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

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        // dayNum: Mon=1 ... Sun=7
        var dayNum = (today.day_of_week == Gregorian.DAY_SUNDAY) ? 7 : today.day_of_week - 1;

        // Time
        var clockTime = System.getClockTime();
        var hours = clockTime.hour;
        if (!System.getDeviceSettings().is24Hour && hours > 12) {
            hours = hours - 12;
        }

        (View.findDrawableById("HourLabel")   as Text).setText(hours.toString());
        (View.findDrawableById("MinuteLabel") as Text).setText(clockTime.min.format("%02d"));


        var actInfo = ActivityMonitor.getInfo();

        // Rolling 7-day km: today + 6 previous days
        var rollingDistance = 0;
        if (actInfo != null && actInfo.distance != null) {
            rollingDistance += actInfo.distance;
        }
        var history = ActivityMonitor.getHistory();
        if (history != null) {
            var daysToAdd = history.size() < 6 ? history.size() : 6;
            for (var j = 0; j < daysToAdd; j++) {
                var d = history[j];
                if (d != null && d.distance != null) { rollingDistance += d.distance; }
            }
        }
        var rollingKm = rollingDistance / 100000.0;
        (View.findDrawableById("KmLabel") as Text).setText(rollingKm.format("%.1f"));

        // Weekly km (resets Monday)
        var weeklyDistance = 0;
        if (actInfo != null && actInfo.distance != null) { weeklyDistance += actInfo.distance; }
        var weekHistory = ActivityMonitor.getHistory();
        if (weekHistory != null) {
            var daysBack = dayNum - 1;
            var available = weekHistory.size() < daysBack ? weekHistory.size() : daysBack;
            for (var j = 0; j < available; j++) {
                var d = weekHistory[j];
                if (d != null && d.distance != null) { weeklyDistance += d.distance; }
            }
        }
        var weeklyKm = weeklyDistance / 100000.0;
        (View.findDrawableById("WeeklyKmLabel") as Text).setText(weeklyKm.format("%.1f"));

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
        if (!settings.phoneConnected && _iconPhoneCancel != null) { dc.drawBitmap(118, 5,  _iconPhoneCancel); }
        if (settings.doNotDisturb    && _iconDnd         != null) { dc.drawBitmap(118, 31, _iconDnd);         }



        // Arc gauge — 7-day rolling km progress
        // Left side: 180° (9h) → 80° (~2h), 20 ticks
        var goalKm   = 21.0;
        var progress = rollingKm / goalKm;
        if (progress > 1.0) { progress = 1.0; }

        var cx       = 130;
        var cy       = 130;
        var radius   = 115;
        var arcStart = 180; // 9h
        var arcSpan  = 80;  // 180°→100°, step≈4.21°, no tick at 90° (12h)

        // Tick gauge — left arc, 20 ticks, pink→yellow gradient up to progress
        var nTicks  = 20;
        var filled  = (progress * nTicks).toNumber();

        for (var i = 0; i < nTicks; i++) {
            var angleDeg = arcStart - i.toFloat() * arcSpan.toFloat() / (nTicks - 1).toFloat();
            var angleRad = angleDeg * Math.PI / 180.0;
            var cosA = Math.cos(angleRad);
            var sinA = Math.sin(angleRad);
            var x1 = (cx + 113.0 * cosA).toNumber();
            var y1 = (cy - 113.0 * sinA).toNumber();
            var x2 = (cx + 121.0 * cosA).toNumber();
            var y2 = (cy - 121.0 * sinA).toNumber();
            if (i < filled) {
                var ratio = i.toFloat() / (nTicks - 1).toFloat();
                dc.setColor(gradientColor(ratio), Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(4);
            } else {
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(2);
            }
            dc.drawLine(x1, y1, x2, y2);
        }

        // Arc gauge — weekly km, top-right quadrant (0°→80°)
        var weekGoal  = 21.0;
        var weekProg  = weeklyKm / weekGoal;
        if (weekProg > 1.0) { weekProg = 1.0; }

        // Tick gauge — right arc, 20 ticks, pink→yellow gradient up to weekProg
        var filledR = (weekProg * nTicks).toNumber();
        for (var i = 0; i < nTicks; i++) {
            var angleDeg = 0.0 + i.toFloat() * 80.0 / (nTicks - 1).toFloat();
            var angleRad = angleDeg * Math.PI / 180.0;
            var cosA = Math.cos(angleRad);
            var sinA = Math.sin(angleRad);
            var x1 = (cx + 113.0 * cosA).toNumber();
            var y1 = (cy - 113.0 * sinA).toNumber();
            var x2 = (cx + 121.0 * cosA).toNumber();
            var y2 = (cy - 121.0 * sinA).toNumber();
            if (i < filledR) {
                var ratio = i.toFloat() / (nTicks - 1).toFloat();
                dc.setColor(gradientColor(ratio), Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(4);
            } else {
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(2);
            }
            dc.drawLine(x1, y1, x2, y2);
        }

        // Battery arc — 6h (265°) to 9h (185°), bottom-left quadrant
        var batPct  = System.getSystemStats().battery;
        var batProg = batPct / 100.0;
        var batStart = 265;
        var batEnd   = 185;
        var batSpan  = 80;

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, batStart, batEnd);
        var batFill = batStart - (batProg * batSpan).toNumber();
        if (batFill < batStart) {
            var batColor;
            if (batPct <= 10) {
                batColor = 0xFF2222;
            } else if (batPct <= 25) {
                batColor = 0xFF6B9D;
            } else {
                batColor = 0xC6FF33;
            }
            dc.setColor(batColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(4);
            dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, batStart, batFill);
        }

        // BPM arc — bottom-right, 3h (355°) to 6h (275°), max=200bpm
        var bpmProg = bpmInt / 200.0;
        if (bpmProg > 1.0) { bpmProg = 1.0; }
        var bpmStart = 355;
        var bpmEnd   = 275;
        var bpmSpan  = 80;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, bpmStart, bpmEnd);
        var bpmFill = (bpmEnd + (bpmProg * bpmSpan)).toNumber();
        if (bpmFill > bpmEnd) {
            var bpmColor;
            if (bpmInt <= 70) {
                bpmColor = 0x0055FF;
            } else if (bpmInt <= 100) {
                bpmColor = 0xC6FF33;
            } else {
                bpmColor = 0xFF6B9D;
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
        if (ratio < 0.333) {
            ra=0x7D; ga=0x39; ba=0xEB;  // violet
            rb=0xEB; gb=0x39; bb=0xC0;  // magenta
            t = ratio * 3.0;
        } else if (ratio < 0.666) {
            ra=0xEB; ga=0x39; ba=0xC0;  // magenta
            rb=0xEB; gb=0xAA; bb=0x39;  // amber
            t = (ratio - 0.333) * 3.0;
        } else {
            ra=0xEB; ga=0xAA; ba=0x39;  // amber
            rb=0xC6; gb=0xFF; bb=0x33;  // lime
            t = (ratio - 0.666) * 3.0;
        }
        var r = (ra + ((rb - ra) * t)).toNumber();
        var g = (ga + ((gb - ga) * t)).toNumber();
        var b = (ba + ((bb - ba) * t)).toNumber();
        return (r << 16) | (g << 8) | b;
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
    }

    // The user has just looked at their watch. Timers and animations may be started here.
    function onExitSleep() as Void {
    }

    // Terminate any active timers and prepare for slow updates.
    function onEnterSleep() as Void {
    }

}
