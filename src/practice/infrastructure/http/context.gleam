import gleam/http.{type Method, Get, Head, Options, Post, Put, Patch, Delete}
import practice/infrastructure/otp/metrics_process.{
  type MetricsProcess, type RequestKind, Read, Write, Other,
}
import practice/infrastructure/otp/repository_process.{
  type RepositoryProcess,
}
import practice/ports/user_repository.{type Repository}

pub type AppContext {
  AppContext(
    repository: Repository,
    metrics: MetricsProcess,
    repository_process: RepositoryProcess,
  )
}

pub fn request_kind(method: Method) -> RequestKind {
  case method {
    Get | Head | Options -> Read
    Post | Put | Patch | Delete -> Write
    _ -> Other
  }
}
