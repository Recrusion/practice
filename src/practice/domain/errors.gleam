pub type DomainError {
  NotFound
  AlreadyExists
  InvalidInput(String)
  StorageError(String)
}

pub fn message(error: DomainError) -> String {
  case error {
    NotFound -> "resource not found"
    AlreadyExists -> "resource already exists"
    InvalidInput(detail) -> detail
    StorageError(detail) -> detail
  }
}
