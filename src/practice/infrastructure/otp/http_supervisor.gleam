import gleam/erlang/process.{type Name}
import gleam/otp/actor
import gleam/otp/factory_supervisor as factory
import gleam/otp/static_supervisor as supervisor
import gleam/otp/supervision
import practice/infrastructure/otp/work.{type Work}
import practice/infrastructure/otp/worker_pool

fn http_supervisor_start(
  worker_name: Name(factory.Message(Work, Nil)),
) -> Result(actor.Started(supervisor.Supervisor), actor.StartError) {
  supervisor.new(supervisor.OneForOne)
  |> supervisor.add(worker_pool.supervised(worker_name))
  |> supervisor.start
}

pub fn start(
  worker_name: Name(factory.Message(Work, Nil)),
) -> supervision.ChildSpecification(supervisor.Supervisor) {
  supervision.supervisor(fn() { http_supervisor_start(worker_name) })
}
