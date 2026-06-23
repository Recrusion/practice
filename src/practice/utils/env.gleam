pub fn get(name: String) -> Result(String, Nil) {
  case erlang_get_env(name) {
    Ok(value) -> Ok(value)
    Error(Nil) -> Error(Nil)
  }
}

pub fn os_type() -> String {
  erlang_os_type()
}

@external(erlang, "os", "getenv")
fn erlang_get_env(name: String) -> Result(String, Nil)

fn erlang_os_type() -> String {
  case erlang_os_type_internal() {
    #("unix", "darwin") -> "darwin"
    #("unix", _) -> "unix"
    #("win32", _) -> "win32"
    _ -> "unknown"
  }
}

@external(erlang, "os", "type")
fn erlang_os_type_internal() -> #(String, String)
