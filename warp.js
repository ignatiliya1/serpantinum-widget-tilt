// A turned and tilted box. shape.angle: degrees about the middle. shape.warp: how far each corner is pulled,
// [[x, y] x 4] from the top left clockwise, in shares of the box's size and before turning. null = not pulled.
.pragma library

function read(props) {
    const angle = Number(props.tiltAngle) || 0;
    let warp = null;
    try {
        const list = JSON.parse(props.tiltCorners || "null");
        if (Array.isArray(list) && list.length === 4 && list.every(p => Array.isArray(p) && p.length === 2 && p.every(v => isFinite(v) && Math.abs(v) < 10))) warp = list;
    } catch (e) {}
    return { angle: angle, warp: warp };
}

function active(shape) { return shape.angle !== 0 || shape.warp !== null; }

function turn(x, y, degrees) {
    const a = degrees * Math.PI / 180, s = Math.sin(a), c = Math.cos(a);
    return [x * c - y * s, x * s + y * c];
}

// where the four corners end up
function corners(w, h, shape) {
    return [[0, 0], [w, 0], [w, h], [0, h]].map((p, i) => {
        const pull = shape.warp ? shape.warp[i] : [0, 0];
        const q = turn(p[0] + pull[0] * w - w / 2, p[1] + pull[1] * h - h / 2, shape.angle);
        return [q[0] + w / 2, q[1] + h / 2];
    });
}

// the perspective map from the box to those corners (Heckbert's square to quad): [a b c, d e f, g h]
function map(w, h, shape) {
    w = Math.max(1, w);
    h = Math.max(1, h);
    const [p, q, r, t] = corners(w, h, shape);
    const sx = p[0] - q[0] + r[0] - t[0], sy = p[1] - q[1] + r[1] - t[1];
    const ax = q[0] - r[0], ay = q[1] - r[1], bx = t[0] - r[0], by = t[1] - r[1];
    const det = ax * by - bx * ay || 1e-6;
    const g = (sx * by - bx * sy) / det, k = (ax * sy - sx * ay) / det;
    return [(q[0] - p[0] + g * q[0]) / w, (t[0] - p[0] + k * t[0]) / h, p[0],
            (q[1] - p[1] + g * q[1]) / w, (t[1] - p[1] + k * t[1]) / h, p[1], g / w, k / h];
}

// a corner pulled past the others would fold the widget over
function valid(w, h, warp) {
    const q = corners(w, h, { angle: 0, warp: warp });
    for (let i = 0; i < 4; i++) {
        const a = q[i], b = q[(i + 1) % 4], c = q[(i + 2) % 4];
        if ((b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0]) < w * h * 0.04) return false;
    }
    return true;
}

// -180 .. 180
function degrees(v) {
    const d = v % 360;
    return Math.round((d > 180 ? d - 360 : d <= -180 ? d + 360 : d) * 10) / 10;
}
