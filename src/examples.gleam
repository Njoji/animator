//// The drawings that a browser with no saved library starts with: each one's
//// name and source.

pub const all = [
  #(
    "fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  fan(30, Point(-200, -200))
}

fn fan(n: Int, start: Point) -> List(Path) {
  case n > 0 {
    True -> [Path(Line(start, Point(n * 10, 200)), 0, 30, 3), ..fan(n - 1, start)]
    False -> []
  }
}
",
  ),
  #(
    "square_spiral",
    "fn draw(shape_slider: Int) -> List(Path) {
  let turns = 20 + shape_slider / 4
  spiral(Point(0, 0), Point(1, 0), 0, turns)
}

fn spiral(p: Point, d: Point, i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let len = { i / 2 + 1 } * 24
      let q = Point(p.x + d.x * len, p.y + d.y * len)
      [
        Path(Line(p, q), i * 3, i * 3 + 3, 3),
        ..spiral(q, Point(0 - d.y, d.x), i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "string_art",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 8 + shape_slider / 10
  list.flatten([
    quadrant(1, 1, n, 0),
    quadrant(-1, 1, n, n + 1),
    quadrant(-1, -1, n, { n + 1 } * 2),
    quadrant(1, -1, n, { n + 1 } * 3),
  ])
}

fn quadrant(sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  strings(0, sx, sy, n, base)
}

fn strings(i: Int, sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  case i > n {
    True -> []
    False -> {
      let a = Point(sx * 420 * i / n, 0)
      let b = Point(0, sy * 420 * { n - i } / n)
      let t = { base + i } * 2
      [Path(Line(a, b), t, t + 8, 2), ..strings(i + 1, sx, sy, n, base)]
    }
  }
}
",
  ),
  #(
    "tree",
    "fn draw(shape_slider: Int) -> List(Path) {
  let depth = 4 + shape_slider / 20
  branch(Point(0, 420), Point(0, -220), 0, depth)
}

fn branch(p: Point, d: Point, level: Int, depth: Int) -> List(Path) {
  case level == depth {
    True -> []
    False -> {
      let q = Point(p.x + d.x, p.y + d.y)
      let left = Point({ d.x - d.y } / 2, { d.y + d.x } / 2)
      let right = Point({ d.x + d.y } / 2, { d.y - d.x } / 2)
      [
        Path(Line(p, q), level * 4, level * 4 + 4, depth - level),
        ..list.append(
          branch(q, left, level + 1, depth),
          branch(q, right, level + 1, depth),
        )
      ]
    }
  }
}
",
  ),
  #(
    "rainbow_rings",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 6 + shape_slider / 10
  rings(0, n)
}

fn rings(i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let r = 40 + i * 28
      let t = i * 4
      [
        Path(ColorCircle(Point(0, 0), r, hsl(i * 40, 80, 55)), t, t + 6, 3),
        ..rings(i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "color_star",
    "fn draw(shape_slider: Int) -> List(Path) {
  let arms = 8
  list.flatten([
    star_arms(0, arms),
    [
      Path(
        ColorPolyline(star_points(0, arms), hsl(shape_slider * 3, 70, 60)),
        0,
        36,
        2,
      ),
    ],
  ])
}

fn star_arms(i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let tip = Point(arm_x(i, 220), arm_y(i, 220))
      [
        Path(
          ColorLine(Point(0, 0), tip, hsl(i * { 360 / n }, 85, 55)),
          i * 3,
          i * 3 + 8,
          3,
        ),
        ..star_arms(i + 1, n)
      ]
    }
  }
}

fn star_points(i: Int, n: Int) -> List(Point) {
  case i == n {
    True -> [Point(arm_x(0, 160), arm_y(0, 160))]
    False -> [Point(arm_x(i, 160), arm_y(i, 160)), ..star_points(i + 1, n)]
  }
}

fn arm_x(i: Int, r: Int) -> Int {
  case i % 8 {
    0 -> r
    1 -> r * 7 / 10
    2 -> 0
    3 -> 0 - r * 7 / 10
    4 -> 0 - r
    5 -> 0 - r * 7 / 10
    6 -> 0
    _ -> r * 7 / 10
  }
}

fn arm_y(i: Int, r: Int) -> Int {
  case i % 8 {
    0 -> 0
    1 -> r * 7 / 10
    2 -> r
    3 -> r * 7 / 10
    4 -> 0
    5 -> 0 - r * 7 / 10
    6 -> 0 - r
    _ -> 0 - r * 7 / 10
  }
}
",
  ),
]
