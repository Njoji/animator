//// Convert each shape into a list of points called a RenderPath.

import gleam/int
import gleam/list
import shape.{
  type Path, type Point, Circle, ColorCircle, ColorLine, ColorPolyline, Line,
  Point, Polyline,
}

@external(javascript, "./math_ffi.mjs", "cos")
fn cos(x: Float) -> Float

@external(javascript, "./math_ffi.mjs", "sin")
fn sin(x: Float) -> Float

const pi = 3.141592653589793

/// One path as canvas.mjs setDrawing consumes it (field by field): the
/// polyline, stroke colour/width, and the start and end times (in tenths of a second)
/// between which the reveal runs — so the renderer's clock needs no shape
/// knowledge.
pub type RenderPath {
  RenderPath(
    points: List(Point),
    thickness: Float,
    color: String,
    start: Float,
    end: Float,
  )
}

/// How many line segments approximate a circle's perimeter.
const circle_segments = 64

// ── The canvas (canvas.mjs) ───────────────────────────────────────────────────

/// Replace the drawing being animated in the page's
/// `<canvas id="animation-canvas">` element. If that element doesn't appear within
/// about 10 seconds, this logs an error to the browser console. This keeps the
/// current time, so a drawing that replaces a finished one appears complete. To
/// animate it from the start, also call reset_clock.
@external(javascript, "./canvas.mjs", "setDrawing")
pub fn set_drawing(paths: List(RenderPath)) -> Nil

/// Set the animation's speed, as a multiple of its normal speed: 1.0 is normal and
/// is where it starts, 0.0 pauses, and a negative rate plays it backward.
/// Time stops at the start of the drawing and when its last path finishes, so
/// playing a finished drawing again takes a call to reset_clock.
@external(javascript, "./canvas.mjs", "setSpeed")
pub fn set_speed(rate: Float) -> Nil

/// Jump the animation back to its start, where the canvas is empty.
@external(javascript, "./canvas.mjs", "resetClock")
pub fn reset_clock() -> Nil

pub fn render_path(path: Path, color: String) -> RenderPath {
  case path.shape {
    Line(a, b) ->
      RenderPath([a, b], path.thickness, color, path.start, path.end)
    ColorLine(a, b, c) ->
      RenderPath([a, b], path.thickness, c, path.start, path.end)
    Circle(center, radius) ->
      RenderPath(
        circle_points(center, radius),
        path.thickness,
        color,
        path.start,
        path.end,
      )
    ColorCircle(center, radius, c) ->
      RenderPath(
        circle_points(center, radius),
        path.thickness,
        c,
        path.start,
        path.end,
      )
    Polyline(points) ->
      RenderPath(points, path.thickness, color, path.start, path.end)
    ColorPolyline(points, c) ->
      RenderPath(points, path.thickness, c, path.start, path.end)
  }
}

/// Sample a closed circle as a polyline so the existing canvas reveal works.
fn circle_points(center: Point, radius: Float) -> List(Point) {
  indices_up_to(circle_segments, [])
  |> list.map(fn(i) {
    let angle =
      2.0 *. pi *. int.to_float(i) /. int.to_float(circle_segments)
    Point(
      center.x +. radius *. cos(angle),
      center.y +. radius *. sin(angle),
    )
  })
}

/// Inclusive [0, n] as a list, built descending then naturally ordered by prepend.
fn indices_up_to(n: Int, acc: List(Int)) -> List(Int) {
  case n < 0 {
    True -> acc
    False -> indices_up_to(n - 1, [n, ..acc])
  }
}
