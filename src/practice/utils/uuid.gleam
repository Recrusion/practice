import gleam/list
import gleam/string

pub fn v4() -> String {
  let bytes_list = generate_random_bytes(16)

  let hex_str =
    list.map(bytes_list, int_to_hex_pair)
    |> string.join("")

  let time_low = string.slice(hex_str, 0, 8)
  let time_mid = string.slice(hex_str, 8, 12)
  let time_hi_and_version_raw = string.slice(hex_str, 12, 16)
  let clock_seq_hi_and_reserved_raw = string.slice(hex_str, 16, 20)
  let node = string.slice(hex_str, 20, 32)

  let time_hi_and_version = string.slice(time_hi_and_version_raw, 0, 3) <> "4"

  let first_hex = string.slice(clock_seq_hi_and_reserved_raw, 0, 1)
  let clock_seq_variant = case first_hex {
    "0" | "1" | "2" | "3" -> "8"
    "4" | "5" | "6" | "7" -> "9"
    "8" | "9" -> "a"
    "a" | "b" -> "b"
    "c" | "d" -> "c"
    "e" | "f" -> "d"
    _ -> "8"
  }
  let clock_seq =
    clock_seq_variant <> string.slice(clock_seq_hi_and_reserved_raw, 1, 3)

  time_low
  <> "-"
  <> time_mid
  <> "-"
  <> time_hi_and_version
  <> "-"
  <> clock_seq
  <> "-"
  <> node
}

fn generate_random_bytes(count: Int) -> List(Int) {
  let now = erlang_now()
  let ref = erlang_make_ref()
  let unique_term = [now, ref]

  let binary_data = erlang_term_to_binary(unique_term)
  let all_bytes = erlang_bin_to_list(binary_data)

  take_or_cycle(all_bytes, count)
}

fn take_or_cycle(list: List(Int), count: Int) -> List(Int) {
  case count <= 0 {
    True -> []
    False ->
      case list {
        [] -> take_or_cycle([0], count)
        [first, ..rest] -> [first, ..take_or_cycle(rest, count - 1)]
      }
  }
}

fn int_to_hex_pair(n: Int) -> String {
  let high = n / 16
  let low = n % 16
  int_to_hex_digit(high) <> int_to_hex_digit(low)
}

fn int_to_hex_digit(n: Int) -> String {
  case n {
    0 -> "0"
    1 -> "1"
    2 -> "2"
    3 -> "3"
    4 -> "4"
    5 -> "5"
    6 -> "6"
    7 -> "7"
    8 -> "8"
    9 -> "9"
    10 -> "a"
    11 -> "b"
    12 -> "c"
    13 -> "d"
    14 -> "e"
    15 -> "f"
    _ -> "0"
  }
}

@external(erlang, "erlang", "now")
fn erlang_now() -> Nil

@external(erlang, "erlang", "make_ref")
fn erlang_make_ref() -> Nil

@external(erlang, "erlang", "term_to_binary")
fn erlang_term_to_binary(term: List(Nil)) -> Nil

@external(erlang, "binary", "bin_to_list")
fn erlang_bin_to_list(binary: Nil) -> List(Int)
