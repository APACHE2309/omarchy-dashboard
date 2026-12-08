// Reads the active Omarchy theme's colors.toml/shell.toml and turns it into the
// dashboard palette. No Qt dependency, so it is unit-tested with node and
// loaded unchanged by QML. When a key is missing the spec's dark defaults are
// used instead, so the widget still looks right on an unusual theme.

var FALLBACK = {
  background: "#050707",
  panel: "#080D0E",
  panelAlt: "#0B1214",
  text: "#D5DADD",
  textBright: "#EAF0F2",
  secondary: "#929DA2",
  cyan: "#21BCE5",
  green: "#24D45A",
  yellow: "#E9D52B",
  orange: "#FF801C",
  red: "#F04444",
  border: "#174D59",
  accent: "#21BCE5"
};

function stripComment(line) {
  var quote = null;
  for (var i = 0; i < line.length; i++) {
    var ch = line.charAt(i);
    if (quote) {
      if (ch === quote && line.charAt(i - 1) !== "\\") quote = null;
    } else if (ch === '"' || ch === "'") {
      quote = ch;
    } else if (ch === "#") {
      return line.slice(0, i);
    }
  }
  return line;
}

function unquote(value) {
  var v = String(value).trim();
  if (v.length >= 2) {
    var first = v.charAt(0), last = v.charAt(v.length - 1);
    if ((first === '"' && last === '"') || (first === "'" && last === "'")) {
      return v.slice(1, -1);
    }
  }
  return v;
}

// Minimal TOML reader: enough for flat keys and [sections] with scalar values.
function parseToml(text) {
  var root = {};
  var sections = {};
  var current = root;
  var lines = String(text || "").split(/\r?\n/);
  for (var i = 0; i < lines.length; i++) {
    var line = stripComment(lines[i]).trim();
    if (line === "") continue;
    if (line.charAt(0) === "[" && line.charAt(line.length - 1) === "]") {
      var name = line.slice(1, -1).trim();
      if (!sections[name]) sections[name] = {};
      current = sections[name];
      continue;
    }
    var eq = line.indexOf("=");
    if (eq < 0) continue;
    var key = line.slice(0, eq).trim();
    var value = unquote(line.slice(eq + 1));
    if (key !== "") current[key] = value;
  }
  return { root: root, sections: sections };
}

function pick(obj, key, fallback) {
  if (obj && typeof obj[key] === "string" && obj[key].length > 0) return obj[key];
  return fallback;
}

function isHex(value) {
  return typeof value === "string" && /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(value);
}

function choose(candidates, fallback) {
  for (var i = 0; i < candidates.length; i++) {
    if (isHex(candidates[i])) return candidates[i];
  }
  return fallback;
}

function buildPalette(colorsText, shellText, followTheme) {
  var parsed = parseToml(colorsText);
  var colors = parsed.root;
  var shell = parseToml(shellText);
  var bar = shell.sections["bar"] || {};
  var popups = shell.sections["popups"] || {};
  var hypr = shell.sections["hyprland"] || {};

  // When theme following is off (or the theme files are missing/empty) the
  // widget uses the exact palette from the design spec.
  var useTheme = followTheme !== false && Object.keys(colors).length > 0;
  if (!useTheme) {
    var plain = {};
    for (var key in FALLBACK) plain[key] = FALLBACK[key];
    plain.themeName = "";
    return plain;
  }

  var accent = choose([colors.accent, hypr["active-border"], bar.text], FALLBACK.accent);

  // Surfaces, text and chrome follow the active Omarchy theme. The data
  // colours (cyan/green/yellow/orange/red) stay fixed because they encode
  // meaning - UV severity, pressure trend, alerts - and must not lose
  // contrast when a theme picks an unusual hue for e.g. "green".
  return {
    background: choose([colors.darker_background, colors.background, popups.background, bar.background], FALLBACK.background),
    panel: choose([colors.dark_background, colors.background, popups.background], FALLBACK.panel),
    panelAlt: choose([colors.lighter_background, colors.selection], FALLBACK.panelAlt),
    text: choose([colors.foreground, popups.text, bar.text], FALLBACK.text),
    textBright: choose([colors.bright_foreground, colors.light_foreground, colors.foreground], FALLBACK.textBright),
    secondary: choose([colors.muted, colors.dark_foreground, colors.light_foreground], FALLBACK.secondary),
    cyan: FALLBACK.cyan,
    green: FALLBACK.green,
    yellow: FALLBACK.yellow,
    orange: FALLBACK.orange,
    red: FALLBACK.red,
    border: choose([colors.selection, colors.muted], FALLBACK.border),
    accent: accent,
    themeName: ""
  };
}

if (typeof module !== "undefined") {
  module.exports = {
    FALLBACK: FALLBACK,
    parseToml: parseToml,
    buildPalette: buildPalette
  };
}
