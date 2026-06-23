import gleam/erlang/process
import gleam/int
import gleam/otp/actor
import gleam/otp/factory_supervisor as factory
import gleam/otp/supervision
import practice/config
import practice/infrastructure/http/context
import practice/infrastructure/http/router
import practice/infrastructure/otp/request_worker
import practice/infrastructure/otp/work
import wisp

pub type WorkerPool {
  WorkerPool(name: WorkerPoolName)
}

pub type WorkerPoolName =
  process.Name(factory.Message(work.Work, Nil))

pub fn create_name() -> WorkerPoolName {
  process.new_name("practice_worker_pool")
}

pub fn supervised(
  name: WorkerPoolName,
) -> supervision.ChildSpecification(factory.Supervisor(work.Work, Nil)) {
  factory.worker_child(request_worker.start)
  |> factory.named(name)
  |> factory.supervised
}

pub fn start_named(
  name: WorkerPoolName,
) -> Result(WorkerPool, actor.StartError) {
  case
    factory.worker_child(request_worker.start)
    |> factory.named(name)
    |> factory.start()
  {
    Ok(_) -> Ok(WorkerPool(name: name))
    Error(e) -> Error(e)
  }
}

pub fn from_name(name: WorkerPoolName) -> WorkerPool {
  WorkerPool(name:)
}

pub fn dispatch(
  pool: WorkerPool,
  ctx: context.AppContext,
  request: router.RequestContext,
) -> wisp.Response {
  let reply = process.new_subject()
  let supervisor = factory.get_by_name(pool.name)
  let item = work.Work(context: ctx, request:, reply:)

  case factory.start_child(supervisor, item) {
    Error(_) -> wisp.internal_server_error()
    Ok(_) ->
      case process.receive(reply, config.request_timeout_ms()) {
        Ok(response) -> response
        Error(_) -> timeout_response()
      }
  }
}

fn timeout_response() -> wisp.Response {
  let ms = int.to_string(config.request_timeout_ms())
  wisp.json_response(
    "{\"error\":\"request timeout exceeded " <> ms <> "ms\"}",
    504,
  )
}
