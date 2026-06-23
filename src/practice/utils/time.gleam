import gleam/int
import gleam/string

pub fn now_rfc3339() -> String {
  erlang_universal_time()
  |> format_rfc3339
}

pub fn monotonic_ms() -> Int {
  erlang_monotonic_time_ms()
}

@external(erlang, "calendar", "universal_time")
fn erlang_universal_time() -> #(#(Int, Int, Int), #(Int, Int, Int))

@external(erlang, "erlang", "monotonic_time")
fn erlang_monotonic_time_ms() -> Int

fn format_rfc3339(datetime: #(#(Int, Int, Int), #(Int, Int, Int))) -> String {
  let #(date, time) = datetime
  let #(year, month, day) = date
  let #(hour, minute, second) = time

  let year_str = int.to_string(year) |> pad_zero(4)
  let month_str = int.to_string(month) |> pad_zero(2)
  let day_str = int.to_string(day) |> pad_zero(2)
  let hour_str = int.to_string(hour) |> pad_zero(2)
  let minute_str = int.to_string(minute) |> pad_zero(2)
  let second_str = int.to_string(second) |> pad_zero(2)

  year_str
  <> "-"
  <> month_str
  <> "-"
  <> day_str
  <> "T"
  <> hour_str
  <> ":"
  <> minute_str
  <> ":"
  <> second_str
  <> "Z"
}

fn pad_zero(value: String, width: Int) -> String {
  let length = string.length(value)
  let padding_needed = width - length
  case padding_needed > 0 {
    True -> string.repeat("0", padding_needed) <> value
    False -> value
  }
}
