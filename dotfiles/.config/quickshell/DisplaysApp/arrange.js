.pragma library

// Geometry and layout logic of the Displays window. A display is
// { description, label, modes, mode, scale, rotation, off, mirror, recover, x, y };
// mirror is the description of the display it repeats, or "";
// its place in the list is its number.

const SNAP = 80      // pixels within which edges line up
const MIN_EDGE = 100 // shortest edge two neighbours share, so the pointer can cross

// Displays that are off or repeat another one have no area of their own.
function hidden(d) {
    return d.off || d.mirror !== ""
}

function modeSize(mode) {
    const match = /^(\d+)x(\d+)/.exec(mode)
    return match ? { w: Number(match[1]), h: Number(match[2]) } : { w: 1920, h: 1080 }
}

// The area a display covers on the desktop.
function rect(d) {
    const size = modeSize(d.mode)
    const turned = d.rotation % 180 !== 0
    return {
        x: d.x, y: d.y,
        w: Math.round((turned ? size.h : size.w) / d.scale),
        h: Math.round((turned ? size.w : size.h) / d.scale)
    }
}

function overlap(a, b) {
    return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h
}

function touches(a, b) {
    const sharedX = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x)
    const sharedY = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y)
    return sharedX === 0 && sharedY > 0 || sharedY === 0 && sharedX > 0
}

// Line up along an edge: snap to the start, end or middle of the neighbour, and keep a shared edge.
function align(position, length, start, size) {
    for (const target of [start, start + size - length, Math.round(start + (size - length) / 2)])
        if (Math.abs(position - target) <= SNAP)
            return target
    const edge = Math.min(MIN_EDGE, length, size)
    return Math.max(start - length + edge, Math.min(start + size - edge, position))
}

// The free spot next to one of the others that is closest to where r is.
function nearestSpot(r, others) {
    let best = null, shortest = Infinity
    for (const o of others) {
        const x = align(r.x, r.w, o.x, o.w), y = align(r.y, r.h, o.y, o.h)
        for (const spot of [{ x: o.x + o.w, y: y }, { x: o.x - r.w, y: y }, { x: x, y: o.y + o.h }, { x: x, y: o.y - r.h }]) {
            const distance = Math.hypot(spot.x - r.x, spot.y - r.y)
            const moved = { x: spot.x, y: spot.y, w: r.w, h: r.h }
            if (distance < shortest && !others.some(other => overlap(moved, other))) {
                best = spot
                shortest = distance
            }
        }
    }
    return best || { x: r.x, y: r.y }
}

// Put display `index` next to the others, after it was dragged or turned on.
function dock(displays, index) {
    const others = displays.filter((d, i) => i !== index && !hidden(d)).map(rect)
    if (hidden(displays[index]) || others.length === 0)
        return displays
    const spot = nearestSpot(rect(displays[index]), others)
    return displays.map((d, i) => i === index ? Object.assign({}, d, spot) : d)
}

// Close gaps and overlaps around display `index`, after its size changed or it was turned off.
function settle(displays, index) {
    const result = displays.slice()
    const start = rect(displays[index])
    const distance = i => Math.hypot(rect(displays[i]).x - start.x, rect(displays[i]).y - start.y)
    const order = displays.map((d, i) => i).filter(i => !hidden(displays[i]))
        .sort((a, b) => distance(a) - distance(b))
    const placed = []
    for (const i of order) {
        const r = rect(result[i])
        if (placed.length > 0 && (placed.some(p => overlap(r, p)) || !placed.some(p => touches(r, p))))
            result[i] = Object.assign({}, result[i], nearestSpot(r, placed))
        placed.push(rect(result[i]))
    }
    return result
}

// Turn display `index` on or off, or let it mirror another. Displays that mirrored it become normal ones.
function show(displays, index, off, mirror) {
    let result = displays.map((d, i) => i === index ? Object.assign({}, d, { off: off, mirror: mirror }) : d)
    if (hidden(result[index])) {
        for (let i = 0; i < result.length; i++) {
            if (result[i].mirror !== result[index].description)
                continue
            result[i] = Object.assign({}, result[i], { mirror: "" })
            result = dock(result, i)
        }
    }
    return settle(dock(result, index), index)
}

// Hyprland only takes scales that give whole pixels.
function scales(mode) {
    const size = modeSize(mode)
    return [1, 1.2, 1.25, 1.5, 1.6, 2, 2.4, 2.5, 3]
        .filter(s => Number.isInteger(Math.round(size.w / s * 1000) / 1000) && Number.isInteger(Math.round(size.h / s * 1000) / 1000))
}

// "2560x1440@59.95Hz" -> "2560x1440@59.95", without repetitions
function modes(available) {
    return available.map(mode => mode.replace(/Hz$/, "")).filter((mode, i, all) => all.indexOf(mode) === i)
}

// The offered mode that is meant by a saved or current one, such as "1920x1200@60.0" by "1920x1200@60.00".
function closestMode(offered, wanted) {
    const size = modeSize(wanted), rate = Number(wanted.split("@")[1] || 60)
    const same = offered.filter(mode => modeSize(mode).w === size.w && modeSize(mode).h === size.h)
    same.sort((a, b) => Math.abs(a.split("@")[1] - rate) - Math.abs(b.split("@")[1] - rate))
    return same[0] || wanted
}

// Name of the saved layout that is in use for these displays, or "" if none fits or several fit equally
// well. Follows select() in layouts.lua.
function activeLayout(layouts, connected) {
    const fits = Object.keys(layouts).map(name => {
        const listed = layouts[name].displays.map(d => d.description)
        return { name: name, count: listed.filter(d => connected.includes(d)).length, size: listed.length }
    }).filter(fit => fit.count > 0).sort((a, b) => b.count - a.count || a.size - b.size)
    if (fits.length === 0 || fits[1] && fits[1].count === fits[0].count && fits[1].size === fits[0].size)
        return ""
    return fits[0].name
}

// The connected displays as editable entries: arranged as on screen, numbered as in the active layout.
function load(monitors, layouts) {
    const name = activeLayout(layouts, monitors.map(m => m.description))
    const listed = name ? layouts[name].displays : []
    const number = m => {
        const index = listed.findIndex(d => d.description === m.description)
        return index === -1 ? listed.length : index
    }
    const displays = monitors.slice().sort((a, b) => number(a) - number(b) || a.x - b.x).map(m => {
        const saved = listed.find(d => d.description === m.description) || {}
        const offered = modes(m.availableModes)
        const position = /^(-?\d+)x(-?\d+)$/.exec(saved.position || "")
        // A display that is off reports no useful state of its own
        const live = !m.disabled
        return {
            description: m.description,
            label: m.name.startsWith("eDP") ? "Laptop" : (m.model || m.name),
            modes: offered,
            mode: live ? closestMode(offered, m.width + "x" + m.height + "@" + m.refreshRate)
                : closestMode(offered, saved.mode || offered[0] || "1920x1080@60"),
            scale: live ? Math.round(m.scale * 100) / 100 : saved.scale || 1,
            rotation: live ? m.transform % 4 * 90 : saved.rotation || 0,
            off: !live,
            mirror: (monitors.find(o => String(o.id) === m.mirrorOf) || { description: "" }).description,
            recover: saved.recover_after_standby === true,
            x: live ? m.x : position ? Number(position[1]) : 0,
            y: live ? m.y : position ? Number(position[2]) : 0
        }
    })
    return { name: name, displays: displays }
}

// What saving under this name does: { replaces, note } or { error }.
function saveTarget(name, active, layouts, connected) {
    if (name === "")
        return { error: "Enter a name for this layout" }
    if (name === active)
        return { replaces: name, note: "Updates \"" + name + "\"" }
    if (layouts[name])
        return { error: "\"" + name + "\" is already used for other displays" }
    const listed = active ? layouts[active].displays : []
    // Layouts are picked by the connected displays, so there can only be one for the same set
    if (listed.length === connected.length && listed.every(d => connected.includes(d.description)))
        return { replaces: active, note: "Renames \"" + active + "\", which is for the same displays" }
    return { replaces: null, note: "Adds a new layout" }
}

// The layout as the display-layout script takes it.
function output(name, replaces, displays) {
    return {
        name: name,
        replaces: replaces,
        displays: displays.map(d => ({
            description: d.description, mode: d.mode,
            position: d.mirror !== "" ? "auto" : Math.round(d.x) + "x" + Math.round(d.y),
            scale: d.scale, rotation: d.rotation, off: d.off, mirror: d.mirror, recover_after_standby: d.recover
        }))
    }
}
