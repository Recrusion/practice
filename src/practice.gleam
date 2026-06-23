import gleam/io
import practice/config
import practice/infrastructure/otp/application

pub fn main() -> Nil {
  case config.from_env() {
    Ok(app_config) -> {
      case application.start(app_config) {
        Ok(state) -> application.run(state)
        Error(reason) -> {
          io.println("failed to start application: " <> reason)
          halt(1)
        }
      }
    }
    Error(reason) -> {
      io.println("invalid configuration: " <> reason)
      halt(1)
    }
  }
}

@external(erlang, "erlang", "halt")
fn halt(status: Int) -> Nil
