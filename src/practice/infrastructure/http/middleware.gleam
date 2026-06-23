import gleam/http.{type Method, Delete, Get, Head, Options, Patch, Post, Put}
import gleam/io
import gleam/json
import practice/config.{type Config, Debug, ErrorLevel, Info, Warn}
import practice/infrastructure/http/router as http_router
import practice/utils/http_utils
import wisp.{type Request, type Response}

pub fn handle_request(
  config: Config,
  request: Request,
  next: fn(http_router.RequestContext) -> Response,
) -> Response {
  let req_ctx = http_router.from_wisp(request)
  let started = http_utils.monotonic_ms()
  let response = next(req_ctx)
  let duration = http_utils.monotonic_ms() - started
  log_request(config, req_ctx, response.status, duration)
  response
}

fn log_request(
  config: Config,
  req_ctx: http_router.RequestContext,
  status_code: Int,
  duration_ms: Int,
) -> Nil {
  case should_log(config, status_code) {
    True -> {
      let entry =
        json.object([
          #("request_id", json.string(req_ctx.request_id)),
          #("method", json.string(method_name(req_ctx.method))),
          #("path", json.string(req_ctx.path)),
          #("status_code", json.int(status_code)),
          #("duration_ms", json.int(duration_ms)),
        ])
      io.println(json.to_string(entry))
    }
    False -> Nil
  }
}

fn should_log(config: Config, status_code: Int) -> Bool {
  case config.log_level {
    Debug -> True
    Info -> True
    Warn -> status_code >= 400
    ErrorLevel -> status_code >= 500
  }
}

fn method_name(method: Method) -> String {
  case method {
    Get -> "GET"
    Post -> "POST"
    Put -> "PUT"
    Delete -> "DELETE"
    Patch -> "PATCH"
    Head -> "HEAD"
    Options -> "OPTIONS"
    _ -> "OTHER"
  }
}
