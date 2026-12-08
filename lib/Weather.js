// Weather presentation helpers: WMO code -> Nerd Font glyph, UV colours and a
// few compact formatters. Pure JS so it is unit-tested with node.

// Nerd Font "weather" glyphs (the same set Omarchy's own weather panel uses).
var ICONS = {
  clearDay: "\uE30D",
  clearNight: "\uE32B",
  partlyDay: "\uE302",
  partlyNight: "\uE32E",
  cloudy: "\uE33D",
  fogDay: "\uE313",
  fogNight: "\uE346",
  showersDay: "\uE308",
  showersNight: "\uE333",
  freezing: "\uE3AD",
  rain: "\uE318",
  snow: "\uE31A",
  thunder: "\uE31D"
};

// Complete WMO code -> icon decision. Conditions that look alike share a glyph
// only when they genuinely are alike (e.g. slight/moderate/heavy rain).
function iconFor(code, isDay) {
  var c = Number(code);
  var day = isDay !== false;
  if (!isFinite(c)) return ICONS.cloudy;
  if (c === 0) return day ? ICONS.clearDay : ICONS.clearNight;
  if (c === 1 || c === 2) return day ? ICONS.partlyDay : ICONS.partlyNight;
  if (c === 3) return ICONS.cloudy;
  if (c === 45 || c === 48) return day ? ICONS.fogDay : ICONS.fogNight;
  if (c >= 51 && c <= 57) return day ? ICONS.showersDay : ICONS.showersNight;
  if (c === 66 || c === 67) return ICONS.freezing;
  if (c === 65) return ICONS.rain;
  if (c >= 61 && c <= 64) return ICONS.rain;
  if (c >= 80 && c <= 82) return ICONS.rain;
  if (c >= 71 && c <= 77) return ICONS.snow;
  if (c === 85 || c === 86) return ICONS.snow;
  if (c >= 95 && c <= 99) return ICONS.thunder;
  return ICONS.cloudy;
}

// Coarse drawing kind for the animated Canvas weather icon. Kept separate from
// the Nerd Font glyphs above so the widget can draw real shapes for every
// family of WMO condition.
function kindFor(code) {
  var c = Number(code);
  if (!isFinite(c)) return "cloudy";
  if (c === 0) return "clear";
  if (c === 1 || c === 2) return "partly";
  if (c === 3) return "cloudy";
  if (c === 45 || c === 48) return "fog";
  if (c === 56 || c === 57 || c === 66 || c === 67) return "freezing";
  if (c >= 51 && c <= 55) return "drizzle";
  if (c >= 61 && c <= 65) return "rain";
  if (c >= 71 && c <= 77) return "snow";
  if (c >= 80 && c <= 82) return "showers";
  if (c === 85 || c === 86) return "snow";
  if (c >= 95 && c <= 99) return "thunder";
  return "cloudy";
}

function uvColor(value, palette) {
  var v = Number(value);
  var pal = palette || {};
  if (!isFinite(v) || v < 3) return pal.green || "#24D45A";
  if (v < 6) return pal.yellow || "#E9D52B";
  if (v < 8) return pal.orange || "#FF801C";
  return pal.red || "#F04444";
}

function trendArrow(trend) {
  if (trend === "Rising") return "\u25B2";
  if (trend === "Falling") return "\u25BC";
  if (trend === "Stable") return "\u2192";
  return "";
}

function tempText(value, unit) {
  if (value === null || value === undefined || value === "") return "--";
  var n = Number(value);
  if (!isFinite(n)) return "--";
  return Math.round(n) + "\u00B0" + (unit || "C");
}

function bareTemp(value) {
  if (value === null || value === undefined || value === "") return "--";
  var n = Number(value);
  if (!isFinite(n)) return "--";
  return Math.round(n) + "\u00B0";
}

function number(value, decimals) {
  if (value === null || value === undefined || value === "") return "--";
  var n = Number(value);
  if (!isFinite(n)) return "--";
  if (decimals === undefined) return String(n);
  return n.toFixed(decimals);
}

function percent(value) {
  if (value === null || value === undefined || value === "") return "--%";
  var n = Number(value);
  if (!isFinite(n)) return "--%";
  return Math.round(n) + "%";
}

function km(value) {
  if (value === null || value === undefined || value === "") return "N/A";
  var n = Number(value);
  if (!isFinite(n)) return "N/A";
  return n.toFixed(2) + " km";
}

function pressure(value) {
  if (value === null || value === undefined || value === "") return "N/A";
  var n = Number(value);
  if (!isFinite(n)) return "N/A";
  return n.toFixed(2) + " hPa";
}

function wind(speed, gust) {
  if (speed === null || speed === undefined || speed === "") return "N/A";
  var n = Number(speed);
  if (!isFinite(n)) return "N/A";
  var text = Math.round(n) + " km/h";
  if (gust !== null && gust !== undefined && gust !== "" && isFinite(Number(gust))) {
    text += " \u00B7 gust " + Math.round(Number(gust));
  }
  return text;
}

// Radial geometry for the moon drawing: the terminator is an ellipse whose
// horizontal radius shrinks to zero at new/full and equals the disc at the
// quarters. `phase` is 0..1 (0 new, 0.5 full).
function moonTerminator(phase) {
  var p = Number(phase);
  if (!isFinite(p)) p = 0;
  p = ((p % 1) + 1) % 1;
  // cos(2*pi*p): +1 at new, -1 at full.
  var k = Math.cos(2 * Math.PI * p);
  return { cos: k, waxing: p < 0.5, illuminated: 0.5 * (1 - k) };
}

if (typeof module !== "undefined") {
  module.exports = {
    ICONS: ICONS,
    iconFor: iconFor,
    kindFor: kindFor,
    uvColor: uvColor,
    trendArrow: trendArrow,
    tempText: tempText,
    bareTemp: bareTemp,
    number: number,
    percent: percent,
    km: km,
    pressure: pressure,
    wind: wind,
    moonTerminator: moonTerminator
  };
}
