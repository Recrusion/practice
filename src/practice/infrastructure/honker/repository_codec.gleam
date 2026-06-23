import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/json
import gleam/result
import practice/domain/errors.{type DomainError, StorageError}
import practice/domain/user
import practice/domain/user_status

pub fn encode_user(user: user.User) -> String {
  user.to_json(user) |> json.to_string
}

pub fn decode_user(payload: String) -> Result(user.User, DomainError) {
  use data <- result.try(case json.parse(payload, decode.dynamic) {
    Ok(value) -> Ok(value)
    Error(_) -> Error(StorageError("invalid stored user payload"))
  })
  use id <- result.try(decode_field(data, "id", decode.string))
  use email <- result.try(decode_field(data, "email", decode.string))
  use name <- result.try(decode_field(data, "name", decode.string))
  use status_raw <- result.try(decode_field(data, "status", decode.string))
  use created_at <- result.try(decode_field(data, "created_at", decode.string))
  use updated_at <- result.try(decode_field(data, "updated_at", decode.string))
  use status <- result.try(case user_status.from_string(status_raw) {
    Ok(status) -> Ok(status)
    Error(Nil) -> Error(StorageError("invalid user status"))
  })
  Ok(user.User(
    id:,
    email:,
    name:,
    status:,
    created_at:,
    updated_at:,
  ))
}

fn decode_field(
  data: Dynamic,
  field: String,
  field_decoder: decode.Decoder(a),
) -> Result(a, DomainError) {
  case decode.run(data, decode.at([field], field_decoder)) {
    Ok(value) -> Ok(value)
    Error(_) -> Error(StorageError("invalid stored user payload"))
  }
}
