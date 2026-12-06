.pragma library

// Paleta oscura tipo "cockpit de entrenamiento"
var bg      = "#0f1526"
var card    = "#1a2338"
var cardHi  = "#232f4d"
var text    = "#eaf0fb"
var sub     = "#8b98b8"
var accent  = "#34d399"
var accentFg= "#06281c"
var heart   = "#f43f5e"
var warn    = "#fbbf24"
var danger  = "#ef4444"

function fmtDuration(s) {
    s = Math.max(0, Math.floor(s || 0))
    var h = Math.floor(s / 3600)
    var m = Math.floor((s % 3600) / 60)
    var sec = s % 60
    function p(n) { return (n < 10 ? "0" : "") + n }
    return (h > 0 ? h + ":" : "") + p(m) + ":" + p(sec)
}

function fmtPace(speedMs) {
    if (!speedMs || speedMs <= 0.1) return "--:--"
    var secPerKm = 1000 / speedMs
    var mm = Math.floor(secPerKm / 60)
    var ss = Math.round(secPerKm % 60)
    if (ss === 60) { mm += 1; ss = 0 }
    return mm + ":" + (ss < 10 ? "0" : "") + ss
}

function fmtAvgPace(speedMs) {
    if (!speedMs || speedMs <= 0.05) return "--:--"
    return fmtPace(speedMs)
}

function fmtKm(m) {
    return ((m || 0) / 1000).toFixed(2)
}

function fmtSpeed(ms) {
    return ((ms || 0) * 3.6).toFixed(1)
}

function fmtDate(iso) {
    if (!iso) return ""
    try {
        var d = new Date(iso)
        if (isNaN(d.getTime())) return iso
        function p(n) { return (n < 10 ? "0" : "") + n }
        return p(d.getDate()) + "/" + p(d.getMonth() + 1) + "/" + d.getFullYear() +
               " " + p(d.getHours()) + ":" + p(d.getMinutes())
    } catch (e) { return iso }
}

// FC máxima estimada — fórmula de Tanaka: 208 - 0.7 * edad
function hrMaxFor(age) {
    age = parseInt(age)
    if (!age || age <= 0 || age > 120) return 0
    return Math.round(208 - 0.7 * age)
}

var ZONES = [
    { key: "zone.z0", name: "Muy suave",  color: "#3a4664", lo: 0,  hi: 50 },
    { key: "zone.z1", name: "Z1 · Recup.",  color: "#38bdf8", lo: 50, hi: 60 },
    { key: "zone.z2", name: "Z2 · Aeróbico", color: "#34d399", lo: 60, hi: 70 },
    { key: "zone.z3", name: "Z3 · Tempo",   color: "#a3e635", lo: 70, hi: 80 },
    { key: "zone.z4", name: "Z4 · Umbral",  color: "#fbbf24", lo: 80, hi: 90 },
    { key: "zone.z5", name: "Z5 · VO2máx",  color: "#f43f5e", lo: 90, hi: 100 }
]

// Devuelve { pct, color, name, range } o null si faltan datos
function zoneFor(bpm, hrMax) {
    if (!bpm || bpm <= 0 || !hrMax || hrMax <= 0) return null
    var pct = Math.round(bpm / hrMax * 100)
    for (var i = 1; i < ZONES.length; i++) {
        if (pct < ZONES[i].hi)
            return { pct: pct, color: ZONES[i].color, key: ZONES[i].key, name: ZONES[i].name,
                     range: ZONES[i].lo + "\u2013" + Math.min(ZONES[i].hi, 100) + "%" }
    }
    var z = ZONES[ZONES.length - 1]
    return { pct: pct, color: z.color, key: z.key, name: z.name, range: "90\u2013100%" }
}

function hrColor(bpm) {
    if (!bpm || bpm <= 0) return "#3a4664"
    if (bpm < 110) return "#34d399"
    if (bpm < 140) return "#a3e635"
    if (bpm < 160) return "#fbbf24"
    return "#f43f5e"
}

var TYPES = {
    "correr":     { key: "type.correr",     label: "Correr",     icon: "🏃", outdoor: true },
    "bici":       { key: "type.bici",       label: "Bici",       icon: "🚴", outdoor: true },
    "caminar":    { key: "type.caminar",    label: "Caminar",    icon: "🚶", outdoor: true },
    "senderismo": { key: "type.senderismo", label: "Senderismo", icon: "🥾", outdoor: true },
    "trail":      { key: "type.trail",      label: "Trail",      icon: "⛰️", outdoor: true },
    "mtb":        { key: "type.mtb",        label: "BTT",        icon: "🚵", outdoor: true },
    "gimnasio":   { key: "type.gimnasio",   label: "Gimnasio",   icon: "🏋️", outdoor: false },
    "natacion":   { key: "type.natacion",   label: "Natación",   icon: "🏊", outdoor: false },
    "otro":       { key: "type.otro",       label: "Otro",       icon: "⚡", outdoor: false }
}

function typeInfo(t) { return TYPES[t] || TYPES["otro"] }