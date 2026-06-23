import gleam/erlang/process.{type Name}
import gleam/otp/actor
import gleam/otp/static_supervisor as supervisor
import gleam/otp/supervision
import practice/infrastructure/otp/repository_process

fn repository_supervisor_start(
  database_path: String,
  repo_name: Name(repository_process.Message),
) -> Result(actor.Started(supervisor.Supervisor), actor.StartError) {
  supervisor.new(supervisor.OneForOne)
  |> supervisor.add(repository_process.supervised(database_path, repo_name))
  |> supervisor.start
}

pub fn start(
  database_path: String,
  repo_name: Name(repository_process.Message),
) -> supervision.ChildSpecification(supervisor.Supervisor) {
  supervision.supervisor(fn() {
    repository_supervisor_start(database_path, repo_name)
  })
}
