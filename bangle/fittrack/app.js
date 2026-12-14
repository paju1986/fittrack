/*
 * FitTrack companion for Bangle.js 2
 * ----------------------------------
 * Runs as a BLE *server* (GATT service 0xFFF0 / characteristic 0xFFF1).
 * The FitTrack phone app connects as a central and writes a small JSON
 * payload every second while a workout is running:
 *
 *   {"st":1,"hr":142,"el":372,"dist":1250.4,"spd":12.1,"hrm":138,"zone":"Z3"}
 *
 *   st   0=idle 1=running 2=paused
 *   hr   current bpm, el elapsed seconds, dist metres, spd km/h,
 *   hrm average bpm, zone zone label (e.g. "Z3")
 *
 * The watch shows: heart rate, timer, distance, speed, average HR and
 * the training zone (colour-coded).
 */

var data = { st: 0, hr: 0, el: 0, dist: 0, spd: 0, hrm: 0, zone: "" };
var connected = false;
var lastRx = 0;  // timestamp of the last payload received

var ZONE_COLORS = {
  "Z0": "#475569", "Z1": "#38bdf8", "Z2": "#4ade80",
  "Z3": "#facc15", "Z4": "#fb923c", "Z5": "#f43f5e",
};

function fmtTime(s) {
  s = Math.max(0, s | 0);
  var h = (s / 3600) | 0, m = ((s % 3600) / 60) | 0, ss = s % 60;
  function p(n) { return (n < 10 ? "0" : "") + n; }
  return h > 0 ? h + ":" + p(m) + ":" + p(ss) : p(m) + ":" + p(ss);
}

function draw() {
  g.reset();
  g.clear("#0f1526");
  if (!connected) {
    g.setColor("#8b93a7");
    g.setFont("6x8", 2);
    g.setFontAlign(0, 0);
    g.drawString("Esperando", 88, 70);
    g.drawString("FitTrack...", 88, 92);
    g.flip();
    return;
  }
  var st = data.st;
  // status line
  g.setColor(st === 1 ? "#4ade80" : st === 2 ? "#facc15" : "#8b93a7");
  g.setFont("6x8", 1);
  g.setFontAlign(-1, -1);
  g.drawString(st === 1 ? "EN CURSO" : st === 2 ? "EN PAUSA" : "SIN ACTIVIDAD", 4, 4);
  // heart rate (big)
  g.setColor(data.hr > 0 ? "#f43f5e" : "#3a4358");
  g.setFont("Vector", 26);
  g.setFontAlign(-1, -1);
  g.drawString((data.hr | 0) + "", 4, 16);
  g.setColor("#8b93a7");
  g.setFont("6x8", 1);
  g.drawString("bpm", 62, 30);
  // timer
  g.setColor("#ffffff");
  g.setFont("Vector", 16);
  g.setFontAlign(1, -1);
  g.drawString(fmtTime(data.el), 172, 20);
  // distance / speed
  g.setFont("6x8", 1);
  g.setColor("#e6e9f2");
  g.setFontAlign(-1, -1);
  g.drawString((data.dist / 1000).toFixed(2) + " km", 4, 52);
  g.setFontAlign(1, -1);
  g.drawString(data.spd.toFixed(1) + " km/h", 172, 52);
  // avg hr
  g.setColor("#8b93a7");
  g.setFontAlign(-1, -1);
  g.drawString("FC media " + (data.hrm | 0), 4, 68);
  // zone bar
  var zc = ZONE_COLORS[(data.zone || "").substr(0, 2)] || "#3a4358";
  g.setColor(zc);
  g.fillRect(4, 82, 172, 100);
  g.setColor("#0f1526");
  g.setFont("6x8", 1);
  g.setFontAlign(0, 0);
  g.drawString(data.zone ? "ZONA " + data.zone : "--", 88, 91);
  g.flip();
}

function onWrite(buf) {
  try {
    // evt.data is an ArrayBuffer; decode it to a JSON string
    var u8 = new Uint8Array(buf);
    var s = "";
    for (var i = 0; i < u8.length; i++) s += String.fromCharCode(u8[i]);
    var d = JSON.parse(s);
    data.st = d.st | 0;
    data.hr = +d.hr || 0;
    data.el = +d.el || 0;
    data.dist = +d.dist || 0;
    data.spd = +d.spd || 0;
    data.hrm = +d.hrm || 0;
    data.zone = d.zone ? "" + d.zone : "";
    // Receiving data proves the phone is connected: the NRF "connection"
    // event is unreliable on this watch, so treat the first payload as the
    // connection signal.
    connected = true;
    lastRx = Date.now();
    draw();
  } catch (e) {
    // ignore malformed payloads
  }
}

// ---- BLE server setup -------------------------------------------------
// NOTE: NRF.setServices expects an OBJECT MAP {serviceUuid: {charUuid: {...}}}
// (Espruino throws a TypeError if you pass an array), and server-side
// writes are delivered through the per-characteristic onWrite handler.
try {
  NRF.setServices({
    0xFFF0: {
      0xFFF1: {
        value: "{}",
        readable: true,
        writable: true,
        maxLen: 200,
        onWrite: function (evt) { onWrite(evt.data); },
      },
    },
  });
  NRF.on("connection", function () { connected = true; draw(); });
  NRF.on("disconnect", function () { connected = false; draw(); });
  draw();
} catch (e) {
  // show the real error instead of a generic hint
  g.clear("#0f1526");
  g.setColor("#f43f5e");
  g.setFont("6x8", 2);
  g.setFontAlign(0, 0);
  g.drawString("BLE error", 88, 70);
  g.setFont("6x8", 1);
  var msg = "" + e;
  g.drawString(msg.slice(0, 22), 88, 90);
  g.drawString(msg.slice(22, 44), 88, 100);
  g.flip();
}

// keep the screen updated; if no payload arrives for 5 s the phone is gone
// (watch slept or app closed) so go back to the waiting screen
setInterval(function () {
  var was = connected;
  if (connected && lastRx && Date.now() - lastRx > 5000) connected = false;
  if (connected || was) draw();
}, 1000);