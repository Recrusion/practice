import gleam/option
import gleam/result
import gleam/string
import practice/domain/errors.{type DomainError, InvalidInput}
import practice/domain/user.{
  type CreateUserInput, type UpdateUserInput, type User,
}
import practice/domain/user_status.{type UserStatus}
import practice/ports/user_repository.{type Repository}

pub fn create_user(
  repo: Repository,
  input: CreateUserInput,
) -> Result(User, DomainError) {
  use _ <- result.try(validate_email(input.email))
  use _ <- result.try(validate_name(input.name))
  repo.create(input)
}

pub fn get_user(repo: Repository, id: String) -> Result(User, DomainError) {
  repo.get_by_id(id)
}

pub fn get_user_by_email(
  repo: Repository,
  email: String,
) -> Result(User, DomainError) {
  use _ <- result.try(validate_email(email))
  repo.get_by_email(email)
}

pub fn list_users_by_status(
  repo: Repository,
  status: UserStatus,
) -> Result(List(User), DomainError) {
  repo.list_by_status(status)
}

pub fn update_user(
  repo: Repository,
  id: String,
  input: UpdateUserInput,
) -> Result(User, DomainError) {
  use _ <- result.try(case input.name {
    option.Some(name) -> validate_name(name)
    option.None -> Ok(Nil)
  })
  repo.update(id, input)
}

pub fn delete_user(repo: Repository, id: String) -> Result(Nil, DomainError) {
  repo.delete(id)
}

fn validate_email(email: String) -> Result(Nil, DomainError) {
  let email = string.trim(email)
  case string.contains(email, "@") {
    True -> Ok(Nil)
    False -> Error(InvalidInput("invalid email"))
  }
}

fn validate_name(name: String) -> Result(Nil, DomainError) {
  case string.trim(name) {
    "" -> Error(InvalidInput("name must not be empty"))
    _ -> Ok(Nil)
  }
}
