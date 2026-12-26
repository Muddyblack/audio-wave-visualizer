.pragma library
.import "WaveDraw.js" as WaveDraw
.import "WaveMath.js" as WaveMath

// Geometry, motion and Canvas drawing of the scene layouts (Skyline, Sleeve,
// Tape, Needles, Big type and Flap board), shared by the widget and the browser
// studio. The widget paints the still parts once and moves them as items; the
// browser repaints everything into one canvas.

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value));
}

// Repeatable 0…1 noise, so a skyline keeps its shape between frames and hosts.
function random(n) {
    const v = Math.sin(n * 127.1 + 31.7) * 43758.5453;
    return v - Math.floor(v);
}

function mix(from, to, amount) {
    const a = WaveMath.color(from), b = WaveMath.color(to);
    return Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount, a.b + (b.b - a.b) * amount, 1);
}

// `count` levels between 0 and 1 from however many bars the feeder sends.
function bands(bars, range, count) {
    const out = [], n = bars.length;
    for (let i = 0; i < count; i++) {
        const from = Math.floor(i * n / count), to = Math.max(from + 1, Math.ceil((i + 1) * n / count));
        let sum = 0, peak = 0;
        for (let j = from; j < to; j++) {
            const value = Number(bars[j]) || 0;
            sum += value;
            peak = Math.max(peak, value);
        }
        out.push(range > 0 && n > 0 ? clamp((sum / (to - from) + peak) / 2 / range, 0, 1) : 0);
    }
    return out;
}

function energy(bars, range) {
    let sum = 0;
    for (let i = 0; i < bars.length; i++)
        sum += Number(bars[i]) || 0;
    return range > 0 && bars.length ? clamp(sum / bars.length / range, 0, 1) : 0;
}

// ── Skyline ───────────────────────────────────────────────────────────────
// Room above a building for its roof, and the height of one floor.
const ROOF = 18;
const FLOOR = 9;

function buildings(width, height) {
    const count = Math.round(clamp(width / 24, 8, 40)), slot = width / count;
    const tallest = Math.max(FLOOR * 3, height - ROOF);
    return Array.from({length: count}, (_, i) => {
        const w = Math.max(4, slot - 2 - random(i) * slot * .16);
        const h = tallest * clamp(.52 + .38 * random(i + 3) + .1 * Math.sin(i * .7), .3, 1);
        return {
            x: i * slot + (slot - w) / 2, width: w, height: h,
            roof: Math.floor(random(i + 7) * 4), seed: i,
            columns: Math.max(2, Math.floor(w / 7)), floors: Math.max(1, Math.floor((h - 8) / FLOOR))
        };
    });
}

// How far a building sinks behind the street, and its lit floors, for a level.
function sink(building, level) {
    return building.height * .3 * (1 - clamp(level, 0, 1));
}
function litFloors(building, level) {
    return Math.round(Math.pow(clamp(level, 0, 1), .7) * building.floors);
}

// One building at the origin, `building.height + ROOF` tall: either its walls
// with dark windows or, with `lit`, only the windows with the light on. Without
// a `light` the windows are cut out of the walls for a colour behind them.
function building(ctx, b, wall, light, lit) {
    const bottom = b.height + ROOF, w = b.width, cut = light === null;
    if (cut || !lit) {
        ctx.fillStyle = wall;
        ctx.fillRect(0, ROOF, w, b.height);
        if (b.roof === 1)
            ctx.fillRect(w / 2 - .6, 4, 1.2, ROOF);
        else if (b.roof === 2)
            ctx.fillRect(w * .2, ROOF - 5, w * .6, 6);
        else if (b.roof === 3) {
            ctx.beginPath();
            ctx.moveTo(0, ROOF + 1);
            ctx.lineTo(w, ROOF - 9);
            ctx.lineTo(w, ROOF + 1);
            ctx.closePath();
            ctx.fill();
        }
    }
    const cell = w / b.columns;
    if (cut)
        ctx.globalCompositeOperation = "destination-out";
    ctx.fillStyle = cut ? "#000000" : light;
    for (let floor = 0; floor < b.floors; floor++) {
        for (let column = 0; column < b.columns; column++) {
            const shade = random(b.seed * 97 + floor * 13 + column * 5);
            if (!lit && shade < .45)
                continue;
            // Lit windows lie over the dim ones, which a cut-out has to include.
            const glow = .55 + .45 * shade, dim = shade < .45 ? 0 : .1;
            ctx.globalAlpha = !lit ? .1 : cut ? glow + (1 - glow) * dim : glow;
            ctx.fillRect(column * cell + cell * .22, bottom - (floor + 1) * FLOOR + 1, cell * .56, 5);
        }
    }
    ctx.globalAlpha = 1;
    ctx.globalCompositeOperation = "source-over";
}

// ── Sleeve ────────────────────────────────────────────────────────────────
// The light on a record stays put while the record turns, so only the label
// needs to move.
function record(ctx, size) {
    const r = size / 2;
    ctx.fillStyle = "#120c10";
    ctx.beginPath();
    ctx.arc(r, r, r, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = "#ffffff";
    ctx.lineWidth = Math.max(.5, size / 220);
    for (const [at, alpha] of [[.96, .16], [.9, .07], [.84, .1], [.78, .06], [.72, .1], [.66, .07], [.6, .1], [.54, .06], [.48, .1]]) {
        ctx.globalAlpha = alpha;
        ctx.beginPath();
        ctx.arc(r, r, r * at, 0, Math.PI * 2);
        ctx.stroke();
    }
    ctx.fillStyle = "#ffffff";
    for (const [angle, alpha] of [[-1.95, .13], [1.19, .13], [-1.8, .07], [1.34, .07]]) {
        ctx.globalAlpha = alpha;
        ctx.beginPath();
        ctx.moveTo(r, r);
        ctx.arc(r, r, r * .985, angle, angle + .38);
        ctx.closePath();
        ctx.fill();
    }
    ctx.globalAlpha = 1;
}

// The paper label, `size` across. Without a `color` its disc is left out.
function label(ctx, size, color, second) {
    const r = size / 2;
    if (color !== null) {
        ctx.fillStyle = color;
        ctx.beginPath();
        ctx.arc(r, r, r, 0, Math.PI * 2);
        ctx.fill();
    }
    ctx.fillStyle = second;
    ctx.beginPath();
    ctx.arc(r, r, r, Math.PI * .12, Math.PI * .88);
    ctx.closePath();
    ctx.fill();
    ctx.fillStyle = "#120c10";
    ctx.globalAlpha = .75;
    ctx.fillRect(r - r * .5, r * .42, r, Math.max(1, r * .11));
    ctx.fillRect(r - r * .3, r * .62, r * .6, Math.max(1, r * .08));
    ctx.globalAlpha = 1;
    ctx.beginPath();
    ctx.arc(r, r, Math.max(1.2, r * .1), 0, Math.PI * 2);
    ctx.fill();
}

// ── Tape ──────────────────────────────────────────────────────────────────
// The cassette is drawn on a 400 × 252 board and scaled as a whole.
const TAPE = {
    width: 400, height: 252, hubY: 128, left: 126, right: 274,
    empty: 28, full: 56, hole: {x: 82, y: 94, width: 236, height: 68}
};

// Reel radii: the left one empties while the right one fills, by tape length.
function reels(progress) {
    const p = clamp(progress, 0, 1), empty = TAPE.empty * TAPE.empty, range = TAPE.full * TAPE.full - empty;
    return [Math.sqrt(empty + range * (1 - p)), Math.sqrt(empty + range * p)];
}

function hub(ctx) {
    ctx.fillStyle = "#f7efe4";
    ctx.beginPath();
    ctx.arc(18, 18, 17, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#160c10";
    ctx.beginPath();
    ctx.arc(18, 18, 10.5, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#f7efe4";
    for (let i = 0; i < 6; i++) {
        ctx.save();
        ctx.translate(18, 18);
        ctx.rotate(i * Math.PI / 3);
        ctx.fillRect(-2, -11.5, 4, 5.5);
        ctx.restore();
    }
}

function filledRound(ctx, x, y, width, height, radius) {
    ctx.beginPath();
    WaveDraw.roundRect(ctx, x, y, width, height, radius);
    ctx.fill();
}

// The label's second stripe, up to the rounded window. It has the moving
// colour, so it stays apart from the large picture around it.
function stripe(ctx, color) {
    const hole = TAPE.hole, r = hole.height / 2, y = hole.y + r;
    const top = Math.asin((y - 98) / r), bottom = Math.asin((y - 110) / r);
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.moveTo(30, 98);
    ctx.arc(hole.x + r, y, r, Math.PI + top, Math.PI + bottom, true);
    ctx.lineTo(30, 110);
    ctx.closePath();
    ctx.moveTo(370, 98);
    ctx.arc(hole.x + hole.width - r, y, r, -top, -bottom, false);
    ctx.lineTo(370, 110);
    ctx.closePath();
    ctx.fill();
}

// Everything else in front of the reels, with the window cut out.
function cassette(ctx, first) {
    ctx.fillStyle = "#f0e3d2";
    filledRound(ctx, 0, 0, 400, 252, 16);
    ctx.strokeStyle = "#c9b49c";
    ctx.lineWidth = 2;
    ctx.beginPath();
    WaveDraw.roundRect(ctx, 5, 5, 390, 242, 12);
    ctx.stroke();
    for (const [x, y] of [[16, 16], [384, 16], [16, 236], [384, 236]]) {
        ctx.fillStyle = "#a8947f";
        ctx.beginPath();
        ctx.arc(x, y, 5, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = "#f0e3d2";
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(x - 3, y);
        ctx.lineTo(x + 3, y);
        ctx.stroke();
    }
    ctx.fillStyle = "#fffaf0";
    filledRound(ctx, 30, 22, 340, 160, 8);
    ctx.strokeStyle = "#d9c8b2";
    ctx.beginPath();
    ctx.moveTo(44, 57);
    ctx.lineTo(356, 57);
    ctx.moveTo(44, 80);
    ctx.lineTo(356, 80);
    ctx.stroke();
    ctx.fillStyle = first;
    ctx.fillRect(30, 86, 340, 12);
    ctx.fillStyle = mix(first, "#0b0709", .82);
    filledRound(ctx, 30, 110, 340, 72, 8);
    ctx.fillRect(30, 110, 340, 20);
    // Plate with the guide holes; the playback buttons sit between them.
    ctx.fillStyle = "#dccbb5";
    ctx.strokeStyle = "#c9b49c";
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(88, 246);
    ctx.lineTo(100, 198);
    ctx.lineTo(300, 198);
    ctx.lineTo(312, 246);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = "#160c10";
    for (const x of [112, 288]) {
        ctx.beginPath();
        ctx.arc(x, 230, 5.5, 0, Math.PI * 2);
        ctx.fill();
    }
    const hole = TAPE.hole;
    ctx.save();
    ctx.globalCompositeOperation = "destination-out";
    ctx.fillStyle = "#000000";
    filledRound(ctx, hole.x, hole.y, hole.width, hole.height, hole.height / 2);
    ctx.restore();
}

// ── Needles ───────────────────────────────────────────────────────────────
// A meter is drawn on a 280 × 170 board; its needle turns on `METER.pivot`.
const METER = {width: 280, height: 170, pivotX: 140, pivotY: 185, needle: 143, rest: -45, sweep: 90, red: .73};

function needleAngle(position) {
    return METER.rest + clamp(position, -.02, 1.06) * METER.sweep;
}

function meter(ctx, name) {
    const paper = ctx.createRadialGradient(140, 170, 0, 140, 170, 200);
    paper.addColorStop(0, "#fff3c9");
    paper.addColorStop(1, "#f0b45c");
    ctx.fillStyle = paper;
    ctx.fillRect(0, 0, 280, 170);
    const ink = "#241a17", red = "#c9281c";
    const polar = (degrees, radius) => {
        const a = degrees * Math.PI / 180;
        return [140 + Math.sin(a) * radius, 185 - Math.cos(a) * radius];
    };
    const arc = (from, to, color, width) => {
        ctx.strokeStyle = color;
        ctx.lineWidth = width;
        ctx.beginPath();
        ctx.arc(140, 185, 136, (from - 90) * Math.PI / 180, (to - 90) * Math.PI / 180);
        ctx.stroke();
    };
    const zero = METER.rest + METER.red * METER.sweep;
    ctx.lineCap = "butt";
    arc(-45, zero, ink, 3);
    arc(zero, 45, red, 7);
    ctx.textAlign = "center";
    ctx.textBaseline = "alphabetic";
    ctx.font = "bold 14px sans-serif";
    [[-20, 0], [-10, 17], [-7, 28], [-5, 38], [-3, 49], [0, 65.7], [1, 73], [2, 81], [3, 90]].forEach(([db, at]) => {
        const from = polar(at - 45, 136), to = polar(at - 45, 147), text = polar(at - 45, 159);
        ctx.strokeStyle = ctx.fillStyle = db < 0 ? ink : red;
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.moveTo(from[0], from[1]);
        ctx.lineTo(to[0], to[1]);
        ctx.stroke();
        ctx.fillText(db > 0 ? "+" + db : String(Math.abs(db)), text[0], text[1] + 5);
    });
    ctx.fillStyle = ink;
    ctx.font = "bold 20px sans-serif";
    ctx.fillText("VU", 140, 112);
    ctx.font = "bold 18px sans-serif";
    ctx.fillText(name, 28, 154);
}

// A meter movement: it accelerates towards the level, overshoots a little and
// settles in about a third of a second.
function swing(state, target, seconds) {
    const stiffness = 13.5, damping = .81;
    let left = clamp(seconds, 0, .2);
    while (left > 0) {
        const dt = Math.min(left, .008);
        state.speed += (stiffness * stiffness * (target - state.position) - 2 * damping * stiffness * state.speed) * dt;
        state.position += state.speed * dt;
        left -= dt;
    }
    return state;
}

// Needle positions for the two channels. Without stereo samples both follow the
// mono spectrum rather than pretending to know the sides.
function channelLevels(samples, bars, range) {
    if (!samples || !samples.length) {
        const mono = clamp(energy(bars, range) * 1.45, 0, 1);
        return [mono, mono];
    }
    return [0, 1].map(channel => {
        let sum = 0;
        for (let i = 0; i < samples.length; i++)
            sum += samples[i][channel] * samples[i][channel];
        // Square root of the RMS: closer to a meter's decibel scale than a line.
        return clamp(Math.sqrt(Math.sqrt(sum / samples.length)) * 1.05, 0, 1);
    });
}

// ── Big type ──────────────────────────────────────────────────────────────
// Letters that can stretch on their own. Joined and stacking scripts keep whole
// words, and marks stay with their letter.
const JOINED = /[\u0590-\u08ff\u0900-\u109f\u1780-\u17ff\ufb1d-\ufdff\ufe70-\ufeff]/;
function letters(word) {
    if (JOINED.test(word))
        return [word];
    const out = [];
    for (const letter of Array.from(word)) {
        const last = out.length - 1;
        if (last >= 0 && (/[\u0300-\u036f\u200d\u20d0-\u20ff\u3099\u309a\ufe00-\ufe0f]/.test(letter) || /\u200d$/.test(out[last])))
            out[last] += letter;
        else
            out.push(letter);
    }
    return out;
}

function fill(words, limit) {
    const lines = [];
    for (const word of words) {
        const last = lines[lines.length - 1];
        if (last !== undefined && last.length + 1 + word.length <= limit)
            lines[lines.length - 1] = last + " " + word;
        else
            lines.push(word);
    }
    return lines;
}

// The line breaks that let the title grow largest in a box of this aspect.
function bigLines(title, aspect) {
    let text = String(title || "").trim().replace(/\s+/g, " ");
    if (Array.from(text).length > 48)
        text = Array.from(text).slice(0, 47).join("").trim() + "…";
    if (!text)
        return [];
    let best = [text], score = 0;
    for (let limit = 1; limit <= text.length; limit++) {
        const lines = fill(text.split(" "), limit), longest = Math.max(...lines.map(line => line.length));
        if (lines.length > 4 || longest > limit)
            continue;
        const size = Math.min(aspect / (longest * .64), 1 / lines.length);
        if (size > score + 1e-6) {
            score = size;
            best = lines;
        }
    }
    return best;
}

// Height of a letter for its level; at rest the title is still readable.
function stretch(level) {
    return .66 + .34 * clamp(level * 1.25, 0, 1);
}

// ── Flap board ────────────────────────────────────────────────────────────
const FLAPS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
const COLUMNS = 20;

function row(text, columns) {
    const chars = Array.from(String(text || "").toUpperCase());
    if (chars.length > columns)
        return chars.slice(0, columns - 1).concat("…");
    return chars.concat(Array(columns - chars.length).fill(" "));
}

// Title, artist and a spare line; a long title takes a second row instead.
function flapText(title, artist, extra, columns) {
    const lines = fill(String(title || "").trim().split(/\s+/), columns);
    if (lines.length > 1)
        return [lines[0], lines.slice(1).join(" "), artist].map(text => row(text, columns));
    return [title, artist, extra].map(text => row(text, columns));
}
// Times on the left, the player on the right when both fit.
function flapTimes(times, source, columns) {
    const left = Array.from(times), right = Array.from(String(source || "").toUpperCase());
    if (!right.length || left.length + right.length + 1 > columns)
        return row(times || source, columns);
    return left.concat(Array(columns - left.length - right.length).fill(" "), right);
}
// Turns left for each cell after a change: a wave from left to right.
function flapTurns(before, after) {
    return after.map((char, i) => before && before[i] === char ? 0 : 4 + i % COLUMNS % 12 + Math.floor(random(i + 5) * 6));
}

function flapGrid(width, height, columns, rows) {
    const gapX = Math.max(1, width / columns * .1), gapY = Math.max(2, height / rows * .1);
    return {gapX: gapX, gapY: gapY, width: (width - gapX * (columns - 1)) / columns, height: (height - gapY * (rows - 1)) / rows};
}

function flaps(ctx, grid, rows, colors) {
    const size = Math.floor(Math.min(grid.height * .7, grid.width * 1.45));
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.font = "bold " + Math.max(1, size) + "px monospace";
    rows.forEach((chars, r) => {
        const y = r * (grid.height + grid.gapY), half = grid.height / 2;
        const face = ctx.createLinearGradient(0, y, 0, y + grid.height);
        face.addColorStop(0, "#403834");
        face.addColorStop(.49, "#332c28");
        face.addColorStop(.5, "#231d1a");
        face.addColorStop(1, "#2d2623");
        chars.forEach((char, c) => {
            const x = c * (grid.width + grid.gapX);
            ctx.fillStyle = face;
            filledRound(ctx, x, y, grid.width, grid.height, 2.5);
            if (char !== " ") {
                ctx.fillStyle = colors[r];
                ctx.fillText(char, x + grid.width / 2, y + half + size * .04);
            }
        });
        // The hinge crosses the letters.
        ctx.fillStyle = "#0b0807";
        ctx.fillRect(0, y + half - .6, chars.length * (grid.width + grid.gapX) - grid.gapX, 1.2);
    });
}

// The bottom row: five steps per flap.
function flapLevels(ctx, grid, levels, colorAt) {
    const step = grid.height / 5;
    levels.forEach((level, c) => {
        const x = c * (grid.width + grid.gapX), lit = Math.round(level * 5);
        const color = colorAt(c / Math.max(1, levels.length - 1));
        for (let s = 0; s < 5; s++) {
            ctx.fillStyle = s < lit ? color : "#2a2421";
            ctx.globalAlpha = s < lit ? .7 + .075 * s : 1;
            ctx.fillRect(x, grid.height - (s + 1) * step, grid.width, step - 1);
        }
    });
    ctx.globalAlpha = 1;
}
