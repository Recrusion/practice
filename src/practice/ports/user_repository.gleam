import practice/domain/errors as errors
import practice/domain/user.{
  type CreateUserInput, type UpdateUserInput, type User,
}
import practice/domain/user_status.{type UserStatus}

pub type Repository {
  Repository(
    create: fn(CreateUserInput) ->
      Result(User, errors.DomainError),
    get_by_id: fn(String) -> Result(User, errors.DomainError),
    get_by_email: fn(String) -> Result(User, errors.DomainError),
    list_by_status: fn(UserStatus) -> Result(List(User), errors.DomainError),
    update: fn(String, UpdateUserInput) -> Result(User, errors.DomainError),
    delete: fn(String) -> Result(Nil, errors.DomainError),
  )
}

pub fn test_stub() -> Repository {
  Repository(
    create: fn(_) { Error(errors.NotFound) },
    get_by_id: fn(_) { Error(errors.NotFound) },
    get_by_email: fn(_) { Error(errors.NotFound) },
    list_by_status: fn(_) { Ok([]) },
    update: fn(_, _) { Error(errors.NotFound) },
    delete: fn(_) { Error(errors.NotFound) },
  )
}
