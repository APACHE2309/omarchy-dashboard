// Pure date/time and calendar maths. Kept free of Qt so it can be unit-tested
// with `node tests/date.test.js` and loaded unchanged by QML.

var WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
var MONTHS = [
  "January", "February", "March", "April", "May", "June",
  "July", "August", "September", "October", "November", "December"
];
var MONTHS_ABBR = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
var WEEKDAY_ABBR = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

function pad2(value) {
  var n = Math.floor(Math.abs(Number(value)));
  return (n < 10 ? "0" : "") + n;
}

function weekdayName(index) {
  return WEEKDAYS[((index % 7) + 7) % 7];
}

function monthName(index) {
  return MONTHS[((index % 12) + 12) % 12];
}

function monthAbbr(index) {
  return MONTHS_ABBR[((index % 12) + 12) % 12];
}

// "Monday, December 7, 2026" — English names regardless of system locale.
function formatLongDate(date) {
  return weekdayName(date.getDay()) + ", " + monthName(date.getMonth()) + " "
    + date.getDate() + ", " + date.getFullYear();
}

function isoDate(date) {
  return date.getFullYear() + "-" + pad2(date.getMonth() + 1) + "-" + pad2(date.getDate());
}

// Gregorian Easter Sunday, used for the movable Croatian holidays. The
// anonymous Gregorian algorithm keeps the calendar self-contained and
// deterministic (no locale or tzdata lookup).
function easterSunday(year) {
  var a = year % 19;
  var b = Math.floor(year / 100);
  var c = year % 100;
  var d = Math.floor(b / 4);
  var e = b % 4;
  var f = Math.floor((b + 8) / 25);
  var g = Math.floor((b - f + 1) / 3);
  var h = (19 * a + b - d - g + 15) % 30;
  var i = Math.floor(c / 4);
  var k = c % 4;
  var l = (32 + 2 * e + 2 * i - h - k) % 7;
  var m = Math.floor((a + 11 * h + 22 * l) / 451);
  var month = Math.floor((h + l - 7 * m + 114) / 31);
  var day = ((h + l - 7 * m + 114) % 31) + 1;
  return new Date(year, month - 1, day);
}

function sameDay(date, year, monthIndex, day) {
  return date.getFullYear() === year && date.getMonth() === monthIndex && date.getDate() === day;
}

// Public holidays for the configured country. Croatia is the widget's default
// and the only country with a complete built-in list; other countries simply
// show no holiday tint rather than guessing.
function holidayName(year, monthIndex, day, countryCode) {
  var country = String(countryCode || "").toUpperCase();
  if (country !== "HR") return "";

  if (monthIndex === 0 && day === 1) return "New Year's Day";
  if (monthIndex === 0 && day === 6) return "Epiphany";
  if (monthIndex === 4 && day === 1) return "Labour Day";
  if (monthIndex === 4 && day === 30) return "Statehood Day";
  if (monthIndex === 5 && day === 22) return "Anti-Fascist Struggle Day";
  if (monthIndex === 7 && day === 5) return "Victory Day";
  if (monthIndex === 7 && day === 15) return "Assumption of Mary";
  if (monthIndex === 10 && day === 1) return "All Saints' Day";
  if (monthIndex === 10 && day === 18) return "Remembrance Day";
  if (monthIndex === 11 && day === 25) return "Christmas Day";
  if (monthIndex === 11 && day === 26) return "St. Stephen's Day";

  var easter = easterSunday(year);
  if (sameDay(easter, year, monthIndex, day)) return "Easter Sunday";
  var easterMonday = new Date(year, easter.getMonth(), easter.getDate() + 1);
  if (sameDay(easterMonday, year, monthIndex, day)) return "Easter Monday";
  var corpusChristi = new Date(year, easter.getMonth(), easter.getDate() + 60);
  if (sameDay(corpusChristi, year, monthIndex, day)) return "Corpus Christi";

  return "";
}

// Calendar day-of-year 1..366 using UTC arithmetic so DST never shifts it.
function dayOfYear(date) {
  var start = Date.UTC(date.getFullYear(), 0, 1);
  var today = Date.UTC(date.getFullYear(), date.getMonth(), date.getDate());
  return Math.floor((today - start) / 86400000) + 1;
}

// ISO-8601 week number (weeks start Monday; week 1 contains the first Thursday).
function isoWeek(date) {
  var d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
  var dayNum = (d.getUTCDay() + 6) % 7; // Monday = 0
  d.setUTCDate(d.getUTCDate() - dayNum + 3); // Thursday of this week
  var firstThursday = Date.UTC(d.getUTCFullYear(), 0, 4);
  var first = new Date(firstThursday);
  var firstDayNum = (first.getUTCDay() + 6) % 7;
  first.setUTCDate(first.getUTCDate() - firstDayNum + 3);
  return 1 + Math.round((d.getTime() - first.getTime()) / (7 * 86400000));
}

function quarter(date) {
  return Math.floor(date.getMonth() / 3) + 1;
}

function startOfDay(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate(), 0, 0, 0, 0);
}

// Time left until local midnight on January 1 of the next calendar year.
function nextNewYear(date) {
  return new Date(date.getFullYear() + 1, 0, 1, 0, 0, 0, 0);
}

function countdown(target, now) {
  var remaining = Math.max(0, Math.floor((target.getTime() - now.getTime()) / 1000));
  var days = Math.floor(remaining / 86400);
  var hours = Math.floor((remaining % 86400) / 3600);
  var minutes = Math.floor((remaining % 3600) / 60);
  var seconds = remaining % 60;
  return {
    total: remaining,
    days: days,
    hours: hours,
    minutes: minutes,
    seconds: seconds,
    text: days + "d " + hours + "h " + minutes + "m " + seconds + "s"
  };
}

function durationParts(seconds) {
  var total = Math.max(0, Math.floor(Number(seconds) || 0));
  var days = Math.floor(total / 86400);
  var hours = Math.floor((total % 86400) / 3600);
  var minutes = Math.floor((total % 3600) / 60);
  var secs = total % 60;
  return {
    total: total, days: days, hours: hours, minutes: minutes, seconds: secs,
    text: days + "d " + hours + "h " + minutes + "m " + secs + "s"
  };
}

// Compact "2d 21h 42m" for uptime and session duration.
function durationShort(seconds) {
  var p = durationParts(seconds);
  return p.days + "d " + p.hours + "h " + p.minutes + "m";
}

// A Date whose *local* getters show the wall clock in a timezone that is
// `offsetSeconds` ahead of UTC. Quickshell's JS engine has no Intl, so the
// offset comes from the Python helper and this shifting is how the widget
// renders another timezone without depending on the system zone.
function wallDate(nowMs, offsetSeconds) {
  var offset = Number(offsetSeconds) || 0;
  var shifted = new Date(Number(nowMs) + offset * 1000);
  return new Date(
    shifted.getUTCFullYear(), shifted.getUTCMonth(), shifted.getUTCDate(),
    shifted.getUTCHours(), shifted.getUTCMinutes(), shifted.getUTCSeconds(),
    shifted.getUTCMilliseconds()
  );
}

// A 42-cell (6 week) Sunday-first grid for the given month. Overflow days from
// the previous/next month are included so columns always line up.
function monthGrid(year, monthIndex, today) {
  var first = new Date(year, monthIndex, 1);
  var start = new Date(year, monthIndex, 1 - first.getDay());
  var cells = [];
  var todayY = today ? today.getFullYear() : -1;
  var todayM = today ? today.getMonth() : -1;
  var todayD = today ? today.getDate() : -1;
  for (var i = 0; i < 42; i++) {
    var d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
    cells.push({
      year: d.getFullYear(),
      month: d.getMonth(),
      day: d.getDate(),
      inMonth: d.getMonth() === monthIndex && d.getFullYear() === year,
      isToday: d.getFullYear() === todayY && d.getMonth() === todayM && d.getDate() === todayD,
      iso: isoDate(d)
    });
  }
  return cells;
}

// Sun position as a fraction of the daylight arc: 0 at sunrise, 1 at sunset.
// Returns a negative number before sunrise and > 1 after sunset so the caller
// can render the sun below the horizon.
function sunFraction(nowMs, sunriseEpoch, sunsetEpoch) {
  if (!isFinite(sunriseEpoch) || !isFinite(sunsetEpoch) || sunsetEpoch <= sunriseEpoch) {
    return { fraction: -1, state: "unavailable" };
  }
  var nowSec = nowMs / 1000;
  if (nowSec < sunriseEpoch) return { fraction: -1, state: "before" };
  if (nowSec > sunsetEpoch) return { fraction: 2, state: "after" };
  return { fraction: (nowSec - sunriseEpoch) / (sunsetEpoch - sunriseEpoch), state: "day" };
}

function hhmm(date) {
  return pad2(date.getHours()) + ":" + pad2(date.getMinutes());
}

if (typeof module !== "undefined") {
  module.exports = {
    WEEKDAYS: WEEKDAYS,
    MONTHS: MONTHS,
    MONTHS_ABBR: MONTHS_ABBR,
    WEEKDAY_ABBR: WEEKDAY_ABBR,
    pad2: pad2,
    weekdayName: weekdayName,
    monthName: monthName,
    monthAbbr: monthAbbr,
    formatLongDate: formatLongDate,
    isoDate: isoDate,
    easterSunday: easterSunday,
    holidayName: holidayName,
    dayOfYear: dayOfYear,
    isoWeek: isoWeek,
    quarter: quarter,
    startOfDay: startOfDay,
    nextNewYear: nextNewYear,
    countdown: countdown,
    durationParts: durationParts,
    durationShort: durationShort,
    wallDate: wallDate,
    monthGrid: monthGrid,
    sunFraction: sunFraction,
    hhmm: hhmm
  };
}
