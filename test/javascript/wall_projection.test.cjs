const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const vm = require("node:vm")

const source = fs.readFileSync(path.join(__dirname, "../../app/assets/javascripts/wall_projection.js"), "utf8")
const WallProjection = vm.runInNewContext(source + "\nWallProjection")
const square = [[0,0], [1,0], [1,1], [0,1]]
const near = (actual, expected) => assert.ok(Math.abs(actual - expected) < 1e-8, actual + " vs " + expected)

function project(wall, x, y) {
  const m = wall.transform(960, 640, 800, 500).slice(9, -1).split(",").map(Number)
  const depth = m[3] * x * 800 + m[7] * y * 500 + 1
  return [(m[0] * x * 800 + m[4] * y * 500 + m[12]) / depth / 960,
          (m[1] * x * 800 + m[5] * y * 500 + m[13]) / depth / 640]
}

test("corner placement and inverse dragging agree across skew and perspective", () => {
  for (const points of [square, [[0.1,0.05], [0.86,0.32], [0.91,0.72], [0.03,0.92]],
                        [[0.6,0], [0.99,0.4], [0.5,0.97], [0.1,0.42]]]) {
    assert.ok(WallProjection.valid(points))
    const wall = new WallProjection(points)
    square.forEach(([x,y], i) => project(wall, x, y).forEach((n,j) => near(n, points[i][j])))
    for (let x = 0; x <= 1; x += 0.125) {
      for (let y = 0; y <= 1; y += 0.125) {
        const [u,v] = wall.unproject(...project(wall, x, y))
        near(u,x)
        near(v,y)
      }
    }
  }
})

test("45 degree presets foreshorten the horizontal axis and scale with depth", () => {
  for (const side of [1,-1]) {
    const wall = new WallProjection(WallProjection.angled(side, 1, 1))
    const size = x => project(wall, x, 1)[1] - project(wall, x, 0)[1]
    assert.ok(side * (size(0) - size(1)) > 0)
    const length = project(wall, 0.50001, 0.5)[0] - project(wall, 0.49999, 0.5)[0]
    near(length / 0.00002 / size(0.5), Math.SQRT1_2)
  }
})

test("automatic height uses the marked rectangle instead of the entire photograph", () => {
  near(new WallProjection(square).aspect(1.5), 1.5)
  near(new WallProjection([[0,0], [1,0], [1,0.5], [0,0.5]]).aspect(1.5), 3)
})

test("folded and collapsed corners are rejected", () => {
  assert.ok(!WallProjection.valid([[0,0], [1,1], [1,0], [0,1]]))
  assert.ok(!WallProjection.valid([[0,0], [1,0], [1,0], [0,1]]))
})
