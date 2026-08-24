var BYTE_UNITS = {
  B: 1,
  KIB: 1024,
  MIB: 1048576,
  GIB: 1073741824,
  TIB: 1099511627776
}

function sizeToBytes(text) {
  var raw = String(text === undefined || text === null ? "" : text).trim()
  if (raw === "") return 0
  var match = raw.match(/^([0-9]*\.?[0-9]+)\s*([A-Za-z]+)$/)
  if (!match) {
    var plain = parseFloat(raw)
    return isFinite(plain) && plain > 0 ? Math.round(plain) : 0
  }
  var value = parseFloat(match[1])
  var unit = match[2].toUpperCase()
  if (!isFinite(value) || !(unit in BYTE_UNITS)) return 0
  return Math.round(value * BYTE_UNITS[unit])
}

function parseDuLine(text) {
  var lines = String(text === undefined || text === null ? "" : text).split("\n")
  for (var i = 0; i < lines.length; i++) {
    var token = lines[i].trim().split(/\s+/)[0]
    if (!token) continue
    var value = parseInt(token, 10)
    return isFinite(value) && value > 0 ? value : 0
  }
  return 0
}

function splitSections(raw) {
  var sections = {}
  var current = ""
  var lines = String(raw === undefined || raw === null ? "" : raw).split("\n")
  for (var i = 0; i < lines.length; i++) {
    var header = lines[i].match(/^==([A-Z]+)==$/)
    if (header) {
      current = header[1]
      sections[current] = []
      continue
    }
    if (current !== "") sections[current].push(lines[i])
  }
  for (var key in sections) sections[key] = sections[key].join("\n")
  return sections
}

function isValidName(name) {
  return /^[A-Za-z0-9][A-Za-z0-9@._+-]*$/.test(String(name || ""))
}

function parseExpacLine(line) {
  var parts = String(line === undefined || line === null ? "" : line).split("|")
  var name = (parts[0] || "").trim()
  if (name === "" || !isValidName(name)) return null
  return {
    name: name,
    repo: (parts[1] || "").trim(),
    sizeBytes: sizeToBytes(parts[2])
  }
}

function parseOrphans(text) {
  var out = []
  var seen = {}
  var lines = String(text === undefined || text === null ? "" : text).split("\n")
  for (var i = 0; i < lines.length; i++) {
    var entry = parseExpacLine(lines[i])
    if (entry && !seen[entry.name]) {
      seen[entry.name] = true
      out.push(entry)
    }
  }
  return out
}

function sweepSummary(raw) {
  var sections = splitSections(raw)
  return {
    orphans: parseOrphans(sections.ORPHANS),
    pkgCacheBytes: parseDuLine(sections.PKGCACHE),
    aurCacheBytes: parseDuLine(sections.AURCACHE)
  }
}

function orphanBytes(orphans) {
  var total = 0
  var list = orphans || []
  for (var i = 0; i < list.length; i++) total += Number(list[i].sizeBytes) || 0
  return total
}

function totalBytes(orphans, pkgCacheBytes, aurCacheBytes) {
  return orphanBytes(orphans) + (Number(pkgCacheBytes) || 0) + (Number(aurCacheBytes) || 0)
}

function formatBytes(bytes) {
  var value = Number(bytes)
  if (!isFinite(value) || value <= 0) return "0 B"
  var units = ["B", "KiB", "MiB", "GiB", "TiB"]
  var index = 0
  while (value >= 1024 && index < units.length - 1) {
    value /= 1024
    index++
  }
  var text = index === 0 ? String(Math.round(value)) : value.toFixed(1)
  if (text.slice(-2) === ".0") text = text.slice(0, -2)
  return text + " " + units[index]
}

function breakdownLabel(orphans, pkgCacheBytes, aurCacheBytes) {
  var parts = []
  var list = orphans || []
  if (list.length > 0)
    parts.push(list.length + (list.length === 1 ? " orphan" : " orphans"))
  if ((Number(pkgCacheBytes) || 0) > 0) parts.push("pacman cache " + formatBytes(pkgCacheBytes))
  if ((Number(aurCacheBytes) || 0) > 0) parts.push("AUR cache " + formatBytes(aurCacheBytes))
  return parts.join(" · ")
}

function removeCommand(names) {
  var safe = []
  var list = names || []
  for (var i = 0; i < list.length; i++) {
    var name = String(list[i] === undefined || list[i] === null ? "" : list[i]).trim()
    if (isValidName(name)) safe.push(name)
  }
  if (safe.length === 0) return []
  return ["pkexec", "pacman", "-Rns", "--noconfirm", "--"].concat(safe)
}

if (typeof module !== "undefined") {
  module.exports = {
    sizeToBytes: sizeToBytes,
    parseDuLine: parseDuLine,
    splitSections: splitSections,
    isValidName: isValidName,
    parseExpacLine: parseExpacLine,
    parseOrphans: parseOrphans,
    sweepSummary: sweepSummary,
    orphanBytes: orphanBytes,
    totalBytes: totalBytes,
    formatBytes: formatBytes,
    breakdownLabel: breakdownLabel,
    removeCommand: removeCommand
  }
}
