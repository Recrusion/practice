import gleam/erlang/process.{type Name}
import gleam/otp/actor
import gleam/otp/static_supervisor as supervisor
import gleam/otp/supervision
import practice/infrastructure/otp/metrics_process

fn metrics_supervisor_start(
  metrics_name: Name(metrics_process.Message),
) -> Result(actor.Started(supervisor.Supervisor), actor.StartError) {
  supervisor.new(supervisor.OneForOne)
  |> supervisor.add(metrics_process.supervised(metrics_name))
  |> supervisor.start
}

pub fn start(
  metrics_name: Name(metrics_process.Message),
) -> supervision.ChildSpecification(supervisor.Supervisor) {
  supervision.supervisor(fn() { metrics_supervisor_start(metrics_name) })
}
