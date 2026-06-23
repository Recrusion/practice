import gleam/list
import gleam/option
import gleam/string
import gleeunit
import practice/domain/errors
import practice/domain/user
import practice/domain/user_status
import practice/infrastructure/honker/connection
import practice/infrastructure/honker/keys
import practice/infrastructure/honker/repository
import practice/infrastructure/honker/repository_codec as codec
import practice/ports/user_repository
import practice/use_cases/user_service
import practice/utils/uuid

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn user_status_roundtrip_test() {
  let assert Ok(status) = user_status.from_string("active")
  assert status == user_status.Active
  assert user_status.to_string(status) == "active"
}

pub fn user_status_blocked_test() {
  let assert Ok(status) = user_status.from_string("blocked")
  assert status == user_status.Blocked
}

pub fn user_status_invalid_test() {
  let assert Error(Nil) = user_status.from_string("unknown")
}

pub fn keys_format_test() {
  assert keys.user_pk("123") == "USER#123"
  assert keys.profile_sk() == "PROFILE"
  assert keys.email_pk("a@b.c") == "EMAIL#a@b.c"
  assert keys.email_sk("123") == "USER#123"
  assert keys.status_pk(user_status.Active) == "STATUS#active"
  assert keys.status_sk("123") == "USER#123"
}

pub fn validate_email_test() {
  let repo = user_repository.test_stub()
  let assert Error(errors.InvalidInput(_)) =
    user_service.create_user(
      repo,
      user.CreateUserInput(email: "invalid", name: "John"),
    )
}

pub fn validate_name_test() {
  let repo = user_repository.test_stub()
  let assert Error(errors.InvalidInput(_)) =
    user_service.create_user(
      repo,
      user.CreateUserInput(email: "user@example.com", name: "   "),
    )
}

pub fn codec_encode_test() {
  let u =
    user.User(
      id: "1",
      email: "a@b.c",
      name: "n",
      status: user_status.Active,
      created_at: "2026-01-01T00:00:00Z",
      updated_at: "2026-01-01T00:00:00Z",
    )
  let payload = codec.encode_user(u)
  assert string.contains(payload, "a@b.c")
}

pub fn repository_create_only_test() {
  let path = "/tmp/honker-create-" <> unique_suffix() <> ".db"
  let assert Ok(conn) = connection.open(path)
  let input = user.CreateUserInput(email: "a@b.c", name: "Test")
  let assert Ok(created) = repository.create(conn, input)
  assert created.email == "a@b.c"
}

fn memory_repo() -> user_repository.Repository {
  let path = "/tmp/honker-gateway-test-" <> unique_suffix() <> ".db"
  let assert Ok(conn) = connection.open(path)
  user_repository.Repository(
    create: fn(input) { repository.create(conn, input) },
    get_by_id: fn(id) { repository.get_by_id(conn, id) },
    get_by_email: fn(email) { repository.get_by_email(conn, email) },
    list_by_status: fn(status) { repository.list_by_status(conn, status) },
    update: fn(id, input) { repository.update(conn, id, input) },
    delete: fn(id) { repository.delete(conn, id) },
  )
}

pub fn repository_crud_flow_test() {
  let repo = memory_repo()
  let input = user.CreateUserInput(email: "user@example.com", name: "John Doe")

  let assert Ok(created) = user_service.create_user(repo, input)
  assert created.email == "user@example.com"
  assert created.name == "John Doe"
  assert created.status == user_status.Active

  let assert Ok(found) = user_service.get_user(repo, created.id)
  assert found.id == created.id

  let assert Ok(by_email) =
    user_service.get_user_by_email(repo, "user@example.com")
  assert by_email.id == created.id

  let update =
    user.UpdateUserInput(
      name: option.Some("Updated Name"),
      status: option.Some(user_status.Blocked),
    )
  let assert Ok(updated) = user_service.update_user(repo, created.id, update)
  assert updated.name == "Updated Name"
  assert updated.status == user_status.Blocked

  let assert Ok(users) =
    user_service.list_users_by_status(repo, user_status.Blocked)
  assert list.length(users) == 1

  let assert Ok(Nil) = user_service.delete_user(repo, created.id)
  let assert Error(_) = user_service.get_user(repo, created.id)
}

pub fn repository_codec_roundtrip_test() {
  let path = "/tmp/honker-codec-" <> unique_suffix() <> ".db"
  let assert Ok(conn) = connection.open(path)
  let input =
    user.CreateUserInput(email: "codec@example.com", name: "Codec User")
  let assert Ok(created) = repository.create(conn, input)
  let assert Ok(decoded) = repository.get_by_id(conn, created.id)
  assert decoded.email == created.email
  assert decoded.name == created.name
}

fn unique_suffix() -> String {
  uuid.v4()
  |> string.slice(0, 8)
}
