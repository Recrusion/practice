import gleam/json
import gleam/option.{type Option}
import practice/domain/user_status

pub type User {
  User(
    id: String,
    email: String,
    name: String,
    status: user_status.UserStatus,
    created_at: String,
    updated_at: String,
  )
}

pub type CreateUserInput {
  CreateUserInput(email: String, name: String)
}

pub type UpdateUserInput {
  UpdateUserInput(name: Option(String), status: Option(user_status.UserStatus))
}

pub fn to_json(user: User) -> json.Json {
  json.object([
    #("id", json.string(user.id)),
    #("email", json.string(user.email)),
    #("name", json.string(user.name)),
    #("status", json.string(user_status.to_string(user.status))),
    #("created_at", json.string(user.created_at)),
    #("updated_at", json.string(user.updated_at)),
  ])
}

pub fn created_id_json(id: String) -> json.Json {
  json.object([#("id", json.string(id))])
}
