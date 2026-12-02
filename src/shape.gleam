//// The drawing Path types produced by the evaluator and rendered by the
//// animator.
////
//// The canvas maps a 1000-wide box centred on the origin onto its full size, and
//// x, y, and thickness are all in those units.

/// A point in world coordinates.
pub type Point {
  Point(x: Float, y: Float)
}

pub type Shape {
  Line(start: Point, end: Point)
  /// A line with an explicit CSS colour string (from a Color record).
  ColorLine(start: Point, end: Point, color: String)
  /// An outlined circle approximated as a polyline for timed reveal.
  Circle(center: Point, radius: Float)
  ColorCircle(center: Point, radius: Float, color: String)
  /// Connected segments through two or more points.
  Polyline(points: List(Point))
  ColorPolyline(points: List(Point), color: String)
}

pub type Path {
  // start and end are the times (in tenths of a second) between which the path is
  // drawn: the reveal runs linearly from nothing at start to the complete shape at
  // end. A path with end <= start appears complete the moment it starts.
  Path(shape: Shape, start: Float, end: Float, thickness: Float)
}
