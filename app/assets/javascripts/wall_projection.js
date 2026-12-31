// Homography from a unit square on the wall to normalized photo coordinates.
// Corner order is top left, top right, bottom right, bottom left.
class WallProjection {
  static valid(points) {
    // Positive turns exclude folded, reversed and nearly collapsed quadrilaterals.
    return points.every(([x, y], i) => {
      const [u, v] = points[(i + 1) % 4]
      const [s, t] = points[(i + 2) % 4]
      return (u - x) * (t - y) - (v - y) * (s - x) > 0.003
    })
  }

  constructor(points) {
    const [[x0, y0], [x1, y1], [x2, y2], [x3, y3]] = points
    const dx = x0 - x1 + x2 - x3, dy = y0 - y1 + y2 - y3
    const det = (x1 - x2) * (y3 - y2) - (x3 - x2) * (y1 - y2)
    this.g = (dx * (y3 - y2) - dy * (x3 - x2)) / det
    this.h = (dy * (x1 - x2) - dx * (y1 - y2)) / det
    this.a = x1 * (1 + this.g) - x0
    this.b = x3 * (1 + this.h) - x0
    this.c = x0
    this.d = y1 * (1 + this.g) - y0
    this.e = y3 * (1 + this.h) - y0
    this.f = y0
  }

  // Estimate the physical rectangle's aspect from its perpendicular axes.
  // Assume a centered camera with square pixels. When a vanishing point is
  // indeterminate, fall back to a typical phone lens in full-frame mode.
  aspect(photoRatio) {
    const ax = this.a - 0.5 * this.g, ay = (this.d - 0.5 * this.g) / photoRatio
    const bx = this.b - 0.5 * this.h, by = (this.e - 0.5 * this.h) / photoRatio
    const longSide = Math.max(1, 1 / photoRatio)
    const focal = Math.sqrt(-(ax * bx + ay * by) / (this.g * this.h))
    const f = focal >= 0.4 * longSide && focal <= 2 * longSide ? focal : 0.85 * longSide
    return Math.hypot(ax, ay, f * this.g) / Math.hypot(bx, by, f * this.h)
  }

  // Invert the projection so the grabbed point stays under the pointer.
  unproject(x, y) {
    const a = this.a - x * this.g, b = this.b - x * this.h
    const d = this.d - y * this.g, e = this.e - y * this.h
    const det = a * e - b * d
    if (Math.abs(det) < 1e-9) return null
    const u = ((x - this.c) * e - (y - this.f) * b) / det
    const v = ((y - this.f) * a - (x - this.c) * d) / det
    return 1 + this.g * u + this.h * v > 0 ? [u, v] : null
  }

  // Convert wall pixels to photo pixels, in CSS column-major order.
  transform(width, height, wallWidth, wallHeight) {
    return "matrix3d(" + [
      this.a * width / wallWidth, this.d * height / wallWidth, 0, this.g / wallWidth,
      this.b * width / wallHeight, this.e * height / wallHeight, 0, this.h / wallHeight,
      0, 0, 1, 0,
      this.c * width, this.f * height, 0, 1
    ].join(",") + ")"
  }

  // Project a centered rectangle through a pinhole camera at ±45 degrees.
  static angled(direction, ratio, photoRatio) {
    const halfDepth = direction * Math.SQRT1_2 / 2
    const distance = 1.55
    const scale = (distance - Math.abs(halfDepth)) * 0.88 / Math.max(Math.SQRT1_2, photoRatio / ratio)
    return [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([x, y]) => {
      const k = scale / (distance + x * halfDepth) / 2
      return [0.5 + k * x * Math.SQRT1_2, 0.5 + k * y * photoRatio / ratio]
    })
  }
}
