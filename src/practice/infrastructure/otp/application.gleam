import gleam/result
import practice/config.{type Config, database_path}
import practice/infrastructure/http/context as app_context
import practice/infrastructure/http/http_server
import practice/infrastructure/otp/metrics_process
import practice/infrastructure/otp/repository_process
import practice/infrastructure/otp/worker_pool

pub type ApplicationState {
  ApplicationState(
    config: Config,
    repository: repository_process.RepositoryProcess,
    metrics: metrics_process.MetricsProcess,
    workers: worker_pool.WorkerPool,
  )
}

pub fn start(config: Config) -> Result(ApplicationState, String) {
  let db_path = database_path(config)
  let repo_name = repository_process.create_name()
  let metrics_name = metrics_process.create_name()
  let worker_name = worker_pool.create_name()
  use _repo <- result.try(
    repository_process.start_named(db_path, repo_name)
    |> result.map_error(fn(_) { "failed to start repository process" }),
  )

  use _metrics <- result.try(
    metrics_process.start_named(metrics_name)
    |> result.map_error(fn(_) { "failed to start metrics process" }),
  )

  use _workers <- result.try(
    worker_pool.start_named(worker_name)
    |> result.map_error(fn(_) { "failed to start worker pool" }),
  )

  Ok(ApplicationState(
    config:,
    repository: repository_process.get_by_name(repo_name),
    metrics: metrics_process.get_by_name(metrics_name),
    workers: worker_pool.from_name(worker_name),
  ))
}

pub fn run(state: ApplicationState) -> Nil {
  let context =
    app_context.AppContext(
      repository: repository_process.as_port(state.repository),
      metrics: state.metrics,
      repository_process: state.repository,
    )

  http_server.run(state.config, context, state.workers)
}
