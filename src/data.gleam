//// The library of saved drawings. A drawing is a name and the source of its draw
//// function.

import examples
import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/result

/// One saved library: which drawing is open, and every named source.
pub type Library {
  Library(selected: String, drawings: List(#(String, String)))
}

const storage_key = "animator-library"

/// Sentinal <option> value that means "create a new drawing".
pub const new_drawing_value = "__new__"

/// Template source used for brand-new drawings.
pub const new_drawing_source = "fn draw(shape_slider: Int) -> List(Path) {\n  [Path(Line(Point(0, 0), Point(100, 100)), 0, 10, 2)]\n}\n"

// ── localStorage (data_ffi.mjs) ───────────────────────────────────────────────

/// The string stored in localStorage under key, or an Error if there isn't one.
@external(javascript, "./data_ffi.mjs", "storageGet")
pub fn storage_get(key: String) -> Result(String, Nil)

/// Store value in localStorage under key, replacing anything already there. If that
/// isn't possible, this logs the reason to the browser console.
@external(javascript, "./data_ffi.mjs", "storageSet")
pub fn storage_set(key: String, value: String) -> Nil

// ── The new-drawing prompt (data_ffi.mjs) ─────────────────────────────────────

/// Prompt the user to name a new drawing; "" (empty string) means they
/// cancelled or left it blank.
@external(javascript, "./data_ffi.mjs", "promptDrawingName")
pub fn prompt_drawing_name() -> String

// ── Library load / save ───────────────────────────────────────────────────────

/// The examples library, with the first example selected.
pub fn default_library() -> Library {
  let selected = case list.first(examples.all) {
    Ok(#(name, _)) -> name
    Error(_) -> "drawing"
  }
  Library(selected:, drawings: examples.all)
}

/// Restore the library from localStorage, or fall back to the examples.
pub fn load_library() -> Library {
  case storage_get(storage_key) {
    Error(_) -> default_library()
    Ok(raw) ->
      case parse_library(raw) {
        Ok(lib) -> normalize(lib)
        Error(_) -> default_library()
      }
  }
}

/// Persist the whole library (selected drawing + every source) under one key.
pub fn save_library(lib: Library) -> Nil {
  storage_set(storage_key, encode_library(lib))
}

/// Source of the currently selected drawing, or a blank template if missing.
pub fn current_source(lib: Library) -> String {
  case list.key_find(lib.drawings, lib.selected) {
    Ok(source) -> source
    Error(_) -> new_drawing_source
  }
}

/// Replace the selected drawing's source (used on every editor change).
pub fn set_current_source(lib: Library, source: String) -> Library {
  put_drawing(lib, lib.selected, source)
}

/// Open an existing drawing by name.
pub fn select(lib: Library, name: String) -> Library {
  case list.key_find(lib.drawings, name) {
    Ok(_) -> Library(..lib, selected: name)
    Error(_) -> lib
  }
}

/// Insert or replace a named drawing and select it.
pub fn put_drawing(lib: Library, name: String, source: String) -> Library {
  let drawings = case list.key_find(lib.drawings, name) {
    Ok(_) ->
      list.map(lib.drawings, fn(pair) {
        case pair.0 == name {
          True -> #(name, source)
          False -> pair
        }
      })
    Error(_) -> list.append(lib.drawings, [#(name, source)])
  }
  Library(selected: name, drawings:)
}

// ── JSON encoding ─────────────────────────────────────────────────────────────

fn encode_library(lib: Library) -> String {
  let drawings =
    list.map(lib.drawings, fn(pair) {
      json.object([
        #("name", json.string(pair.0)),
        #("source", json.string(pair.1)),
      ])
    })
    |> json.preprocessed_array

  json.object([
    #("selected", json.string(lib.selected)),
    #("drawings", drawings),
  ])
  |> json.to_string
}

fn parse_library(raw: String) -> Result(Library, Nil) {
  json.parse(raw, library_decoder())
  |> result.replace_error(Nil)
}

fn library_decoder() -> decode.Decoder(Library) {
  use selected <- decode.field("selected", decode.string)
  use drawings <- decode.field("drawings", decode.list(drawing_decoder()))
  decode.success(Library(selected:, drawings:))
}

fn drawing_decoder() -> decode.Decoder(#(String, String)) {
  use name <- decode.field("name", decode.string)
  use source <- decode.field("source", decode.string)
  decode.success(#(name, source))
}

/// Ensure selected names a real drawing; otherwise pick the first / default.
fn normalize(lib: Library) -> Library {
  case lib.drawings {
    [] -> default_library()
    [#(first, _), ..] ->
      case list.key_find(lib.drawings, lib.selected) {
        Ok(_) -> lib
        Error(_) -> Library(..lib, selected: first)
      }
  }
}
