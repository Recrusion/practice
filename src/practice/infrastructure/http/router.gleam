import gleam/bit_array
import gleam/dynamic/decode
import gleam/http.{type Method, Delete, Get, Post, Put}
import gleam/io
import gleam/json
import gleam/list
import gleam/option
import gleam/string
import practice/domain/errors
import practice/domain/user
import practice/domain/user_status
import practice/infrastructure/http/context as app_context
import practice/infrastructure/http/openapi
import practice/infrastructure/http/swagger_ui
import practice/infrastructure/otp/metrics_process
import practice/infrastructure/otp/repository_process
import practice/use_cases/user_service
import practice/utils/http_utils
import wisp.{type Request, type Response}

pub type RequestContext {
  RequestContext(
    request_id: String,
    method: Method,
    path: String,
    body: String,
    query: List(#(String, String)),
  )
}

pub fn from_wisp(request: Request) -> RequestContext {
  RequestContext(
    request_id: http_utils.new_request_id(),
    method: request.method,
    path: request.path,
    body: read_body(request),
    query: wisp.get_query(request),
  )
}

pub fn handle(
  ctx: app_context.AppContext,
  req_ctx: RequestContext,
) -> Response {
  let method_str = case req_ctx.method {
    Get -> "GET"
    Post -> "POST"
    Put -> "PUT"
    Delete -> "DELETE"
    _ -> "OTHER"
  }
  let _ =
    io.println(
      "router.handle: method=" <> method_str <> " path=" <> req_ctx.path,
    )
  let started = http_utils.monotonic_ms()
  let response = route(ctx, req_ctx)
  let duration = http_utils.monotonic_ms() - started
  metrics_process.record(
    ctx.metrics,
    app_context.request_kind(req_ctx.method),
    response.status,
    duration,
  )
  response
}

fn route(ctx: app_context.AppContext, req_ctx: RequestContext) -> Response {
  case req_ctx.method, req_ctx.path {
    Get, "/health" ->
      json_response(200, json.object([#("status", json.string("ok"))]))
    Get, "/ready" -> readiness(ctx)
    Get, "/metrics" -> text_response(200, metrics_process.render(ctx.metrics))
    Get, "/openapi.json" -> text_response(200, openapi.spec())
    Get, "/docs" -> text_response(200, swagger_ui.page())
    Post, "/api/v1/users" -> create_user(ctx, req_ctx.body)
    Post, "/api/users" -> create_user(ctx, req_ctx.body)
    Get, path -> {
      case classify_get_path(path) {
        GetByEmail(email) -> get_by_email(ctx, email)
        GetById(id) -> get_by_id(ctx, id)
        ListUsers -> list_by_status(ctx, req_ctx.query)
        Unknown -> json_error(404, "not found")
      }
    }
    Put, path -> {
      case extract_id(path) {
        Ok(id) -> update_user(ctx, id, req_ctx.body)
        Error(response) -> response
      }
    }
    Delete, path -> {
      case extract_id(path) {
        Ok(id) -> delete_user(ctx, id)
        Error(response) -> response
      }
    }
    _, _ -> json_error(404, "not found")
  }
}

pub type GetRoute {
  GetByEmail(String)
  GetById(String)
  ListUsers
  Unknown
}

fn classify_get_path(path: String) -> GetRoute {
  let email_prefix = "/api/v1/users/by-email/"
  let id_prefix = "/api/v1/users/"
  let email_prefix_alt = "/api/users/email/"
  let id_prefix_alt = "/api/users/"

  case path {
    "/api/v1/users" -> ListUsers
    _ ->
      case string.starts_with(path, email_prefix) {
        True -> GetByEmail(string.drop_start(path, string.length(email_prefix)))
        False ->
          case string.starts_with(path, email_prefix_alt) {
            True ->
              GetByEmail(string.drop_start(
                path,
                string.length(email_prefix_alt),
              ))
            False ->
              case string.starts_with(path, id_prefix) {
                True ->
                  GetById(string.drop_start(path, string.length(id_prefix)))
                False ->
                  case string.starts_with(path, id_prefix_alt) {
                    True ->
                      GetById(string.drop_start(
                        path,
                        string.length(id_prefix_alt),
                      ))
                    False -> Unknown
                  }
              }
          }
      }
  }
}

fn readiness(ctx: app_context.AppContext) -> Response {
  case repository_process.ready(ctx.repository_process) {
    True -> json_response(200, json.object([#("status", json.string("ready"))]))
    False ->
      json_response(503, json.object([#("status", json.string("not ready"))]))
  }
}

fn create_user(ctx: app_context.AppContext, body: String) -> Response {
  case json.parse(body, create_decoder()) {
    Ok(input) ->
      case user_service.create_user(ctx.repository, input) {
        Ok(created) -> json_response(201, user.created_id_json(created.id))
        Error(error) -> domain_error(error)
      }
    Error(_) -> json_error(400, "invalid request body")
  }
}

fn get_by_id(ctx: app_context.AppContext, id: String) -> Response {
  case user_service.get_user(ctx.repository, id) {
    Ok(found) -> json_response(200, user.to_json(found))
    Error(error) -> domain_error(error)
  }
}

fn get_by_email(ctx: app_context.AppContext, email: String) -> Response {
  case user_service.get_user_by_email(ctx.repository, email) {
    Ok(found) -> json_response(200, user.to_json(found))
    Error(error) -> domain_error(error)
  }
}

fn list_by_status(
  ctx: app_context.AppContext,
  query: List(#(String, String)),
) -> Response {
  case find_query(query, "status") {
    Ok(status_raw) ->
      case user_status.from_string(status_raw) {
        Ok(status) ->
          case user_service.list_users_by_status(ctx.repository, status) {
            Ok(users) -> {
              let items = json.array(users, fn(item) { user.to_json(item) })
              json_response(200, json.object([#("items", items)]))
            }
            Error(error) -> domain_error(error)
          }
        Error(Nil) -> json_error(400, "invalid status")
      }
    Error(response) -> response
  }
}

fn update_user(
  ctx: app_context.AppContext,
  id: String,
  body: String,
) -> Response {
  case json.parse(body, update_fields_decoder()) {
    Ok(#(name, status_raw)) ->
      case parse_optional_status(status_raw) {
        Ok(status) ->
          case
            user_service.update_user(
              ctx.repository,
              id,
              user.UpdateUserInput(name:, status:),
            )
          {
            Ok(updated) -> json_response(200, user.to_json(updated))
            Error(error) -> domain_error(error)
          }
        Error(Nil) -> json_error(400, "invalid status")
      }
    Error(_) -> json_error(400, "invalid request body")
  }
}

fn update_fields_decoder() -> decode.Decoder(
  #(option.Option(String), option.Option(String)),
) {
  use name <- decode.optional_field(
    "name",
    option.None,
    decode.optional(decode.string),
  )
  use status_raw <- decode.optional_field(
    "status",
    option.None,
    decode.optional(decode.string),
  )
  decode.success(#(name, status_raw))
}

fn parse_optional_status(
  raw: option.Option(String),
) -> Result(option.Option(user_status.UserStatus), Nil) {
  case raw {
    option.None -> Ok(option.None)
    option.Some(value) ->
      case user_status.from_string(value) {
        Ok(status) -> Ok(option.Some(status))
        Error(Nil) -> Error(Nil)
      }
  }
}

fn delete_user(ctx: app_context.AppContext, id: String) -> Response {
  case user_service.delete_user(ctx.repository, id) {
    Ok(Nil) -> wisp.no_content()
    Error(error) -> domain_error(error)
  }
}

fn create_decoder() -> decode.Decoder(user.CreateUserInput) {
  use email <- decode.field("email", decode.string)
  use name <- decode.field("name", decode.string)
  decode.success(user.CreateUserInput(email:, name:))
}

fn extract_id(path: String) -> Result(String, Response) {
  let prefix = "/api/v1/users/"
  case string.drop_start(path, string.length(prefix)) {
    "" -> Error(json_error(400, "missing user id"))
    id -> Ok(id)
  }
}

fn find_query(
  query: List(#(String, String)),
  key: String,
) -> Result(String, Response) {
  case list.find(query, fn(pair) { pair.0 == key }) {
    Ok(#(_, value)) -> Ok(value)
    Error(Nil) -> Error(json_error(400, "missing status query parameter"))
  }
}

fn domain_error(error: errors.DomainError) -> Response {
  case error {
    errors.NotFound -> json_error(404, errors.message(error))
    errors.AlreadyExists -> json_error(409, errors.message(error))
    errors.InvalidInput(_) -> json_error(400, errors.message(error))
    _ -> json_error(500, errors.message(error))
  }
}

fn json_response(status: Int, body: json.Json) -> Response {
  wisp.json_response(json.to_string(body), status)
}

fn json_error(status: Int, message: String) -> Response {
  json_response(status, json.object([#("error", json.string(message))]))
}

fn text_response(status: Int, body: String) -> Response {
  wisp.response(status) |> wisp.string_body(body)
}

fn read_body(request: Request) -> String {
  case wisp.read_body_bits(request) {
    Ok(body) ->
      case bit_array.to_string(body) {
        Ok(text) -> text
        Error(Nil) -> ""
      }
    Error(Nil) -> ""
  }
}
