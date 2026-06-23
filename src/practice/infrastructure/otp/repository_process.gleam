import gleam/erlang/process as process
import gleam/otp/actor
import gleam/otp/supervision
import gleam/result
import practice/config
import practice/domain/errors.{type DomainError}
import practice/domain/user.{
  type CreateUserInput, type UpdateUserInput, type User,
}
import practice/domain/user_status.{type UserStatus}
import practice/infrastructure/honker/connection
import practice/infrastructure/honker/repository
import practice/ports/user_repository

pub type Message {
  Create(CreateUserInput, process.Subject(Result(User, DomainError)))
  GetById(String, process.Subject(Result(User, DomainError)))
  GetByEmail(String, process.Subject(Result(User, DomainError)))
  ListByStatus(UserStatus, process.Subject(Result(List(User), DomainError)))
  Update(String, UpdateUserInput, process.Subject(Result(User, DomainError)))
  Delete(String, process.Subject(Result(Nil, DomainError)))
  Ping(process.Subject(Bool))
}

pub type RepositoryProcess {
  RepositoryProcess(subject: process.Subject(Message))
}

pub fn create_name() -> process.Name(Message) {
  process.new_name("practice_repository")
}

pub fn start(
  database_path: String,
) -> Result(actor.Started(RepositoryProcess), actor.StartError) {
  start_named(database_path, create_name())
}

pub fn start_named(
  database_path: String,
  actor_name: process.Name(Message),
) -> Result(actor.Started(RepositoryProcess), actor.StartError) {
  case connection.open(database_path) {
    Ok(conn) ->
      actor.new(conn)
      |> actor.on_message(handle_message)
      |> actor.named(actor_name)
      |> actor.start
      |> result.map(fn(started) {
        actor.Started(
          pid: started.pid,
          data: RepositoryProcess(subject: started.data),
        )
      })
    Error(_) ->
      Error(actor.InitFailed("failed to open honker database"))
  }
}

pub fn supervised(
  database_path: String,
  actor_name: process.Name(Message),
) -> supervision.ChildSpecification(RepositoryProcess) {
  supervision.worker(fn() { start_named(database_path, actor_name) })
}

pub fn get_by_name(actor_name: process.Name(Message)) -> RepositoryProcess {
  RepositoryProcess(subject: process.named_subject(actor_name))
}

pub fn as_port(repo: RepositoryProcess) -> user_repository.Repository {
  let subject = repo.subject
  let timeout = config.request_timeout_ms()
  user_repository.Repository(
    create: fn(input) {
      actor.call(subject, timeout, fn(reply) { Create(input, reply) })
    },
    get_by_id: fn(id) {
      actor.call(subject, timeout, fn(reply) { GetById(id, reply) })
    },
    get_by_email: fn(email) {
      actor.call(subject, timeout, fn(reply) { GetByEmail(email, reply) })
    },
    list_by_status: fn(status) {
      actor.call(subject, timeout, fn(reply) { ListByStatus(status, reply) })
    },
    update: fn(id, input) {
      actor.call(subject, timeout, fn(reply) { Update(id, input, reply) })
    },
    delete: fn(id) {
      actor.call(subject, timeout, fn(reply) { Delete(id, reply) })
    },
  )
}

pub fn ready(repo: RepositoryProcess) -> Bool {
  actor.call(repo.subject, 5000, fn(reply) { Ping(reply) })
}

fn handle_message(
  conn: connection.HonkerConnection,
  message: Message,
) -> actor.Next(connection.HonkerConnection, Message) {
  case message {
    Create(input, reply) -> {
      actor.send(reply, repository.create(conn, input))
      actor.continue(conn)
    }
    GetById(id, reply) -> {
      actor.send(reply, repository.get_by_id(conn, id))
      actor.continue(conn)
    }
    GetByEmail(email, reply) -> {
      actor.send(reply, repository.get_by_email(conn, email))
      actor.continue(conn)
    }
    ListByStatus(status, reply) -> {
      actor.send(reply, repository.list_by_status(conn, status))
      actor.continue(conn)
    }
    Update(id, input, reply) -> {
      actor.send(reply, repository.update(conn, id, input))
      actor.continue(conn)
    }
    Delete(id, reply) -> {
      actor.send(reply, repository.delete(conn, id))
      actor.continue(conn)
    }
    Ping(reply) -> {
      actor.send(reply, True)
      actor.continue(conn)
    }
  }
}
