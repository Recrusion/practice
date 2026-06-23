import gleam/string

pub type UserStatus {
  Active
  Blocked
}

pub fn default() -> UserStatus {
  Active
}

pub fn to_string(status: UserStatus) -> String {
  case status {
    Active -> "active"
    Blocked -> "blocked"
  }
}

pub fn from_string(value: String) -> Result(UserStatus, Nil) {
  case string.lowercase(string.trim(value)) {
    "active" -> Ok(Active)
    "blocked" -> Ok(Blocked)
    _ -> Error(Nil)
  }
}
