//// Drawing a program: call its draw function on the shape slider's value and
//// convert the list it returns into the Paths the animator renders.
////
//// The user's integers become the Float fields the geometry needs.

import errors.{type EvalError, BadDrawing, PathLimit}
import evaluator.{type GlobalFrame, type Value, VData, VInt, VList}
import gleam/int
import gleam/list
import gleam/result
import limits
import shape.{
  type Path, type Point, type Shape, Circle, ColorCircle, ColorLine,
  ColorPolyline, Line, Path, Point, Polyline,
}

/// Call the program's draw function on shape_slider, returning its list of
/// paths or the evaluation error, so the app can show failures.
pub fn try_draw(
  shape_slider: Int,
  global: GlobalFrame,
) -> Result(List(Path), EvalError) {
  case evaluator.run("draw", [VInt(shape_slider)], global) {
    Ok(VList(items)) ->
      // The step allowance bounds what evaluation can build, but the
      // renderer redraws every path each frame, so a finished drawing is
      // also capped.
      case list.length(items) > limits.path_limit {
        True -> Error(PathLimit)
        False -> list.try_map(items, to_path)
      }
    Ok(_) -> Error(BadDrawing("return value of draw is not a list"))
    Error(err) -> Error(err)
  }
}

fn to_path(v: Value) -> Result(Path, EvalError) {
  case v {
    VData("Path", [shape, VInt(start), VInt(end), VInt(thickness)]) -> {
      use s <- result.try(to_shape(shape))
      Ok(Path(
        s,
        int.to_float(start),
        int.to_float(end),
        int.to_float(thickness),
      ))
    }
    _ -> Error(BadDrawing("some element is not a well-formed path"))
  }
}

fn to_shape(v: Value) -> Result(Shape, EvalError) {
  case v {
    VData("Line", [start, end]) -> {
      use a <- result.try(to_point(start))
      use b <- result.try(to_point(end))
      Ok(Line(a, b))
    }
    VData("ColorLine", [start, end, color]) -> {
      use a <- result.try(to_point(start))
      use b <- result.try(to_point(end))
      use c <- result.try(to_color(color))
      Ok(ColorLine(a, b, c))
    }
    VData("Circle", [center, VInt(radius)]) -> {
      use o <- result.try(to_point(center))
      Ok(Circle(o, int.to_float(radius)))
    }
    VData("ColorCircle", [center, VInt(radius), color]) -> {
      use o <- result.try(to_point(center))
      use c <- result.try(to_color(color))
      Ok(ColorCircle(o, int.to_float(radius), c))
    }
    VData("Polyline", [points]) -> {
      use pts <- result.try(to_points(points))
      Ok(Polyline(pts))
    }
    VData("ColorPolyline", [points, color]) -> {
      use pts <- result.try(to_points(points))
      use c <- result.try(to_color(color))
      Ok(ColorPolyline(pts, c))
    }
    _ -> Error(BadDrawing("a Path's shape must be a recognized shape"))
  }
}

fn to_points(v: Value) -> Result(List(Point), EvalError) {
  case v {
    VList(items) -> {
      use pts <- result.try(list.try_map(items, to_point))
      case pts {
        [] -> Error(BadDrawing("a polyline needs at least two points"))
        [_] -> Error(BadDrawing("a polyline needs at least two points"))
        _ -> Ok(pts)
      }
    }
    _ -> Error(BadDrawing("polyline points must be a list"))
  }
}

fn to_point(v: Value) -> Result(Point, EvalError) {
  case v {
    VData("Point", [VInt(x), VInt(y)]) ->
      Ok(Point(int.to_float(x), int.to_float(y)))
    _ -> Error(BadDrawing("expected a Point"))
  }
}

/// Turn a Color(r, g, b) record into a CSS colour the canvas can stroke with.
fn to_color(v: Value) -> Result(String, EvalError) {
  case v {
    VData("Color", [VInt(r), VInt(g), VInt(b)]) ->
      Ok(
        "rgb("
        <> int.to_string(byte(r))
        <> ", "
        <> int.to_string(byte(g))
        <> ", "
        <> int.to_string(byte(b))
        <> ")",
      )
    _ -> Error(BadDrawing("expected a Color(r, g, b)"))
  }
}

fn byte(n: Int) -> Int {
  case n < 0 {
    True -> 0
    False ->
      case n > 255 {
        True -> 255
        False -> n
      }
  }
}
