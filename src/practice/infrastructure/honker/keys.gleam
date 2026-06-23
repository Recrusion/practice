import practice/domain/user_status

pub fn user_pk(id: String) -> String {
  "USER#" <> id
}

pub fn profile_sk() -> String {
  "PROFILE"
}

pub fn email_pk(email: String) -> String {
  "EMAIL#" <> email
}

pub fn email_sk(id: String) -> String {
  "USER#" <> id
}

pub fn status_pk(status: user_status.UserStatus) -> String {
  "STATUS#" <> user_status.to_string(status)
}

pub fn status_sk(id: String) -> String {
  "USER#" <> id
}
