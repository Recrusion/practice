import gleam/int
import practice/utils/env

pub type Config {
  Config(
    port: Int,
    honker_host: String,
    honker_port: Int,
    log_level: LogLevel,
    secret_key_base: String,
  )
}

pub type LogLevel {
  Debug
  Info
  Warn
  ErrorLevel
}

pub fn from_env() -> Result(Config, String) {
  let port = 8080
  let honker_host = "localhost"
  let honker_port = 9000
  let log_level = Info
  let secret_key_base = "honker-gateway-dev-secret-key-base-32chars"

  Ok(Config(port:, honker_host:, honker_port:, log_level:, secret_key_base:))
}

pub fn database_path(config: Config) -> String {
  "./data/honker-"
  <> config.honker_host
  <> "-"
  <> int.to_string(config.honker_port)
  <> ".db"
}

pub fn honker_extension_path() -> String {
  default_extension_path()
}

pub fn request_timeout_ms() -> Int {
  500
}

fn default_extension_path() -> String {
  case env.os_type() {
    "darwin" -> "./lib/libhonker_ext.dylib"
    _ -> "./lib/libhonker_ext.so"
  }
}

pub fn log_level_name(level: LogLevel) -> String {
  case level {
    Debug -> "debug"
    Info -> "info"
    Warn -> "warn"
    ErrorLevel -> "error"
  }
}
