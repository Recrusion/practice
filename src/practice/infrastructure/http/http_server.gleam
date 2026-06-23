import gleam/erlang/process
import mist
import practice/config.{type Config}
import practice/infrastructure/http/context as app_context
import practice/infrastructure/http/middleware
import practice/infrastructure/http/router
import practice/infrastructure/otp/worker_pool
import wisp
import wisp/wisp_mist

pub fn run(
  config: Config,
  context: app_context.AppContext,
  _workers: worker_pool.WorkerPool,
) -> Nil {
  let handler = fn(request: wisp.Request) -> wisp.Response {
    middleware.handle_request(config, request, fn(req_ctx) {
      router.handle(context, req_ctx)
    })
  }

  let assert Ok(_) =
    handler
    |> wisp_mist.handler(config.secret_key_base)
    |> mist.new
    |> mist.port(config.port)
    |> mist.start

  process.sleep_forever()
}
