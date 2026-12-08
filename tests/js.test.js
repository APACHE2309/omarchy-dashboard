/*
 * Node tests for the pure JS logic. Run:
 *   node ~/.config/quickshell/omarchy-dashboard/tests/js.test.js
 */
'use strict';

const assert = require('assert');
const path = require('path');
const fs = require('fs');

const root = path.resolve(__dirname, '..');
const D = require(path.join(root, 'lib', 'DateMath.js'));
const W = require(path.join(root, 'lib', 'Weather.js'));
const T = require(path.join(root, 'lib', 'Theme.js'));

let passed = 0;
function test(name, fn) {
  try {
    fn();
    passed++;
    console.log('ok   - ' + name);
  } catch (err) {
    console.error('FAIL - ' + name);
    throw err;
  }
}

// ---- DateMath ----
test('formatLongDate is English', () => {
  assert.strictEqual(D.formatLongDate(new Date(2026, 11, 7)), 'Monday, December 7, 2026');
});

test('dayOfYear', () => {
  assert.strictEqual(D.dayOfYear(new Date(2026, 11, 7)), 341);
  assert.strictEqual(D.dayOfYear(new Date(2026, 0, 1)), 1);
  assert.strictEqual(D.dayOfYear(new Date(2024, 11, 31)), 366);
  assert.strictEqual(D.dayOfYear(new Date(2026, 11, 31)), 365);
});

test('ISO week numbers', () => {
  assert.strictEqual(D.isoWeek(new Date(2026, 11, 7)), 50);
  assert.strictEqual(D.isoWeek(new Date(2026, 0, 1)), 1);
  assert.strictEqual(D.isoWeek(new Date(2024, 11, 31)), 1);
  assert.strictEqual(D.isoWeek(new Date(2026, 11, 31)), 53);
});

test('quarter', () => {
  assert.strictEqual(D.quarter(new Date(2026, 0, 15)), 1);
  assert.strictEqual(D.quarter(new Date(2026, 3, 1)), 2);
  assert.strictEqual(D.quarter(new Date(2026, 8, 1)), 3);
  assert.strictEqual(D.quarter(new Date(2026, 11, 7)), 4);
});

test('nextNewYear rolls to next calendar year', () => {
  const ny = D.nextNewYear(new Date(2026, 11, 7));
  assert.strictEqual(ny.getFullYear(), 2027);
  assert.strictEqual(ny.getMonth(), 0);
  assert.strictEqual(ny.getDate(), 1);
});

test('Croatian public holidays include fixed and Easter-based days', () => {
  assert.strictEqual(D.holidayName(2026, 0, 1, 'HR'), "New Year's Day");
  assert.strictEqual(D.holidayName(2026, 4, 30, 'HR'), 'Statehood Day');
  assert.strictEqual(D.holidayName(2026, 11, 25, 'HR'), 'Christmas Day');
  assert.strictEqual(D.holidayName(2026, 3, 5, 'HR'), 'Easter Sunday');
  assert.strictEqual(D.holidayName(2026, 3, 6, 'HR'), 'Easter Monday');
  assert.strictEqual(D.holidayName(2026, 5, 4, 'HR'), 'Corpus Christi');
  assert.strictEqual(D.holidayName(2026, 11, 24, 'HR'), '');
  assert.strictEqual(D.holidayName(2026, 0, 1, 'DE'), '');
});

test('countdown is never negative', () => {
  const target = new Date(2027, 0, 1, 0, 0, 0);
  const before = D.countdown(target, new Date(2026, 11, 7, 14, 36, 16));
  assert.ok(before.total > 0);
  assert.strictEqual(before.days, 24);
  const after = D.countdown(target, new Date(2027, 0, 1, 0, 0, 1));
  assert.strictEqual(after.total, 0);
  assert.strictEqual(after.text, '0d 0h 0m 0s');
});

test('durationParts', () => {
  const secs = 2 * 86400 + 21 * 3600 + 42 * 60 + 23;
  assert.strictEqual(D.durationParts(secs).text, '2d 21h 42m 23s');
  assert.strictEqual(D.durationParts(-5).text, '0d 0h 0m 0s');
});

test('monthGrid aligns Sunday-first and flags today', () => {
  const today = new Date(2026, 11, 7);
  const cells = D.monthGrid(2026, 11, today);
  assert.strictEqual(cells.length, 42);
  // 1 Dec 2026 is a Tuesday -> two leading overflow cells from November.
  assert.strictEqual(cells[0].inMonth, false);
  assert.strictEqual(cells[0].month, 10);
  assert.strictEqual(cells[2].day, 1);
  assert.strictEqual(cells[2].inMonth, true);
  const todays = cells.filter(c => c.isToday);
  assert.strictEqual(todays.length, 1);
  assert.strictEqual(todays[0].day, 7);
  assert.strictEqual(todays[0].month, 11);
});

test('monthGrid handles a 6-row month and leap February', () => {
  const feb = D.monthGrid(2024, 1, new Date(2024, 1, 1));
  assert.strictEqual(feb.filter(c => c.inMonth).length, 29);
  const aug = D.monthGrid(2026, 7, new Date(2026, 7, 1));
  assert.strictEqual(aug.length, 42);
});

test('sunFraction states', () => {
  const rise = 1000, set = 2000;
  assert.strictEqual(D.sunFraction(500 * 1000, rise, set).state, 'before');
  assert.strictEqual(D.sunFraction(1500 * 1000, rise, set).state, 'day');
  assert.ok(Math.abs(D.sunFraction(1500 * 1000, rise, set).fraction - 0.5) < 1e-9);
  assert.strictEqual(D.sunFraction(2500 * 1000, rise, set).state, 'after');
  assert.strictEqual(D.sunFraction(0, NaN, set).state, 'unavailable');
});

// ---- Weather ----
test('each major condition has a distinct icon', () => {
  const seen = new Set();
  [0, 2, 3, 45, 61, 71, 95].forEach(code => seen.add(W.iconFor(code, true)));
  assert.strictEqual(seen.size, 7);
});

test('night and day clear sky differ', () => {
  assert.notStrictEqual(W.iconFor(0, true), W.iconFor(0, false));
});

test('unknown weather code falls back to cloudy, not a number', () => {
  assert.strictEqual(W.iconFor(12345, true), W.ICONS.cloudy);
  assert.strictEqual(W.kindFor(12345), 'cloudy');
});

test('weather drawing kinds cover every WMO family', () => {
  assert.strictEqual(W.kindFor(0), 'clear');
  assert.strictEqual(W.kindFor(2), 'partly');
  assert.strictEqual(W.kindFor(3), 'cloudy');
  assert.strictEqual(W.kindFor(45), 'fog');
  assert.strictEqual(W.kindFor(53), 'drizzle');
  assert.strictEqual(W.kindFor(63), 'rain');
  assert.strictEqual(W.kindFor(67), 'freezing');
  assert.strictEqual(W.kindFor(75), 'snow');
  assert.strictEqual(W.kindFor(81), 'showers');
  assert.strictEqual(W.kindFor(95), 'thunder');
});

test('uvColor thresholds', () => {
  const pal = { green: 'g', yellow: 'y', orange: 'o', red: 'r' };
  assert.strictEqual(W.uvColor(1, pal), 'g');
  assert.strictEqual(W.uvColor(4, pal), 'y');
  assert.strictEqual(W.uvColor(7, pal), 'o');
  assert.strictEqual(W.uvColor(9, pal), 'r');
  assert.strictEqual(W.uvColor(12, pal), 'r');
});

test('moonTerminator endpoints', () => {
  assert.ok(W.moonTerminator(0).illuminated < 0.001);
  assert.ok(W.moonTerminator(0.5).illuminated > 0.999);
  assert.ok(Math.abs(W.moonTerminator(0.25).illuminated - 0.5) < 1e-9);
  assert.strictEqual(W.moonTerminator(0.25).waxing, true);
  assert.strictEqual(W.moonTerminator(0.75).waxing, false);
});

test('formatters are safe on missing data', () => {
  assert.strictEqual(W.tempText(null, 'C'), '--');
  assert.strictEqual(W.km(null), 'N/A');
  assert.strictEqual(W.pressure(undefined), 'N/A');
  assert.strictEqual(W.percent(2), '2%');
});

// ---- Theme ----
test('palette from a real Omarchy theme', () => {
  const dir = process.env.HOME + '/.local/state/omarchy/current/theme';
  const colors = fs.readFileSync(path.join(dir, 'colors.toml'), 'utf8');
  const shell = fs.existsSync(path.join(dir, 'shell.toml'))
    ? fs.readFileSync(path.join(dir, 'shell.toml'), 'utf8') : '';
  const pal = T.buildPalette(colors, shell);
  ['background', 'panel', 'text', 'secondary', 'cyan', 'green', 'yellow', 'orange', 'red', 'border', 'accent']
    .forEach(key => assert.ok(/^#/.test(pal[key]), key + ' = ' + pal[key]));
});

test('palette falls back when theme is empty', () => {
  const pal = T.buildPalette('', '');
  assert.strictEqual(pal.background, T.FALLBACK.background);
  assert.strictEqual(pal.cyan, T.FALLBACK.cyan);
});

test('toml parser ignores comments and handles sections', () => {
  const parsed = T.parseToml('# c\naccent = "#123456" # tail\n[bar]\nbackground = "#000000"\n');
  assert.strictEqual(parsed.root.accent, '#123456');
  assert.strictEqual(parsed.sections.bar.background, '#000000');
});

console.log('\n' + passed + ' JS tests passed');
