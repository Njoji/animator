//// Animator -- an application for program-generated drawings.

import builtins
import data.{type Library}
import drawing
import editor
import errors
import gleam/float
import gleam/int
import gleam/list
import gleam/result
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import parser
import render
import shape.{type Path}

/// Stroke colour for animated paths.
const path_color = "#d4c5a0"

/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
pub const public_url = "https://njoji.github.io/animator/"

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = True

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url = "https://drive.google.com/file/d/1wYVLireOA7HUsaqcIka6hxFcIsjSqco1/view"

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = True

const default_shape_slider = 10

const default_speed = 1.0

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    // The code in the editor.
    source: String,
    // Whether the code editor is shown.
    code_open: Bool,
    // Empty while the drawing is valid; otherwise a parse/eval error message.
    error: String,
    // Value passed to draw as shape_slider, in [0, 100].
    shape_slider: Int,
    // Animation rate: 1.0 is normal, 0 pauses, negative plays backward.
    speed: Float,
    // Named drawings + which one is open (persisted in localStorage).
    library: Library,
  )
}

pub type Msg {
  SetCode(String)
  SetShapeSlider(Int)
  SetSpeed(Float)
  SelectDrawing(String)

  // Layout controls
  ToggleCode
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  let library = data.load_library()
  let source = data.current_source(library)
  let model =
    Model(
      source:,
      code_open: True,
      error: "",
      shape_slider: default_shape_slider,
      speed: default_speed,
      library:,
    )
  let #(model, draw_effect) = open_source(model, source, clear_on_error: True)
  #(
    model,
    effect.batch([
      editor.mount(source, SetCode),
      draw_effect,
      effect.from(fn(_) { render.set_speed(default_speed) }),
      persist(model.library),
    ]),
  )
}

/// Turn evaluated Paths into RenderPaths and push them to the canvas.
fn animate(paths: List(Path)) -> Effect(Msg) {
  let rendered =
    list.map(paths, fn(path) { render.render_path(path, path_color) })
  effect.from(fn(_) { render.set_drawing(rendered) })
}

fn clear_canvas() -> Effect(Msg) {
  effect.from(fn(_) { render.set_drawing([]) })
}

fn persist(library: Library) -> Effect(Msg) {
  effect.from(fn(_) { data.save_library(library) })
}

// Parse and evaluate a draw function at the given shape-slider value, returning
// the rendered paths on success, or a human-readable message on failure.
fn run_source(shape_slider: Int, source: String) -> Result(List(Path), String) {
  case parser.parse_program(source, builtins.global_frame()) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      // Convert Error(EvalError) to Error(String) with a useful error message.
      |> result.map_error(errors.error_message)
  }
}

/// Evaluate `source` into the model. When `clear_on_error` is True (opening a
/// saved drawing), a failure clears the canvas; live typing keeps the last draw.
fn open_source(
  model: Model,
  source: String,
  clear_on_error clear_on_error: Bool,
) -> #(Model, Effect(Msg)) {
  case run_source(model.shape_slider, source) {
    Ok(paths) -> #(Model(..model, error: "", source:), animate(paths))
    Error(msg) -> {
      let model = Model(..model, error: msg, source:)
      let effect = case clear_on_error {
        True -> clear_canvas()
        False -> effect.none()
      }
      #(model, effect)
    }
  }
}

/// Re-run the current source with the model's shape slider and update the canvas.
fn redraw(model: Model) -> #(Model, Effect(Msg)) {
  open_source(model, model.source, clear_on_error: False)
}

/// Switch to an existing drawing: remount the editor, evaluate, and persist.
fn open_drawing(model: Model, name: String) -> #(Model, Effect(Msg)) {
  let library = data.select(model.library, name)
  let source = data.current_source(library)
  let model = Model(..model, library:)
  let #(model, draw_effect) = open_source(model, source, clear_on_error: True)
  #(
    model,
    effect.batch([
      editor.mount(source, SetCode),
      draw_effect,
      persist(model.library),
    ]),
  )
}

/// Prompt for a name and add a new drawing, or leave the library unchanged.
fn create_drawing(model: Model) -> #(Model, Effect(Msg)) {
  case data.prompt_drawing_name() {
    "" -> #(model, effect.none())
    name -> {
      let library =
        data.put_drawing(model.library, name, data.new_drawing_source)
      let source = data.current_source(library)
      let model = Model(..model, library:)
      let #(model, draw_effect) =
        open_source(model, source, clear_on_error: True)
      #(
        model,
        effect.batch([
          editor.mount(source, SetCode),
          draw_effect,
          persist(model.library),
        ]),
      )
    }
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())

    // After each keystroke, evaluate, update the saved source, and persist.
    SetCode(text) -> {
      let library = data.set_current_source(model.library, text)
      let model = Model(..model, library:)
      let #(model, draw_effect) =
        open_source(model, text, clear_on_error: False)
      #(model, effect.batch([draw_effect, persist(model.library)]))
    }

    SetShapeSlider(value) -> redraw(Model(..model, shape_slider: value))

    SetSpeed(rate) -> #(
      Model(..model, speed: rate),
      effect.from(fn(_) { render.set_speed(rate) }),
    )

    SelectDrawing(value) ->
      case value == data.new_drawing_value {
        True -> create_drawing(model)
        False -> open_drawing(model, value)
      }
  }
}

// ── View ──────────────────────────────────────────────────────────────────
//
// Two side-by-side panes: the code editor on the left and its rendered output on
// the right. The code column can be hidden to expand the right pane.

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  // The code column still exists even when hidden (CSS collapses it) so the
  // mounted CodeMirror editor keeps its state across show/hide.
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [
      view_drawing_select(model),
      editor.view_panel(ToggleCode),
    ]),
    view_anim(model),
  ])
}

fn view_drawing_select(model: Model) -> Element(Msg) {
  let options =
    list.map(model.library.drawings, fn(pair) {
      let #(name, _) = pair
      html.option(
        [
          attr.value(name),
          attr.selected(name == model.library.selected),
        ],
        name,
      )
    })
  let new_option =
    html.option([attr.value(data.new_drawing_value)], "New drawing…")

  html.div([attr.class("library-bar")], [
    html.label([attr.class("library-label")], [
      html.span([], [html.text("Drawing")]),
      html.select(
        [
          attr.class("library-select"),
          attr.attribute("data-test-id", "drawing-select"),
          event.on_change(SelectDrawing),
        ],
        list.append(options, [new_option]),
      ),
    ]),
  ])
}

fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("canvas-area")], [
    view_reveal_code(model),
    html.canvas([attr.id("animation-canvas"), attr.class("canvas")]),
    view_error(model),
    view_controls(model),
  ])
}

fn view_error(model: Model) -> Element(Msg) {
  case model.error {
    "" -> element.none()
    msg -> html.pre([attr.class("output")], [html.text(msg)])
  }
}

fn view_controls(model: Model) -> Element(Msg) {
  html.div([attr.class("controls")], [
    view_slider(
      label: "Shape",
      test_id: "shape-slider",
      value: int.to_string(model.shape_slider),
      min: "0",
      max: "100",
      step: "1",
      on_input: fn(raw) {
        case int.parse(raw) {
          Ok(n) -> SetShapeSlider(n)
          Error(_) -> SetShapeSlider(model.shape_slider)
        }
      },
    ),
    view_slider(
      label: "Speed",
      test_id: "speed-slider",
      value: float.to_string(model.speed),
      min: "-3",
      max: "3",
      step: "0.1",
      on_input: fn(raw) {
        case parse_speed(raw) {
          Ok(rate) -> SetSpeed(rate)
          Error(_) -> SetSpeed(model.speed)
        }
      },
    ),
  ])
}

/// HTML range endpoints are often "3" / "-3" without a decimal point; Gleam's
/// float.parse rejects those, so also accept plain integers.
fn parse_speed(raw: String) -> Result(Float, Nil) {
  case float.parse(raw) {
    Ok(rate) -> Ok(rate)
    Error(_) ->
      case int.parse(raw) {
        Ok(n) -> Ok(int.to_float(n))
        Error(_) -> Error(Nil)
      }
  }
}

fn view_slider(
  label label: String,
  test_id test_id: String,
  value value: String,
  min min: String,
  max max: String,
  step step: String,
  on_input on_input: fn(String) -> Msg,
) -> Element(Msg) {
  html.label([attr.class("control")], [
    html.span([attr.class("control-label")], [html.text(label)]),
    html.input([
      attr.type_("range"),
      attr.class("control-slider"),
      attr.attribute("data-test-id", test_id),
      attr.min(min),
      attr.max(max),
      attr.step(step),
      attr.value(value),
      event.on_input(on_input),
    ]),
    html.span([attr.class("control-value")], [html.text(value)]),
  ])
}

// The button that brings the code column back, overlaid on the top-left of the
// right pane. Nothing is rendered while the column is already showing (its own
// header holds the button that hides it).
fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn reveal-code"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}
