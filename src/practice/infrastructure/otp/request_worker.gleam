import gleam/io
import gleam/otp/actor
import gleam/result
import practice/infrastructure/http/router
import practice/infrastructure/otp/work.{type Work}

pub fn start(work: Work) -> Result(actor.Started(Nil), actor.StartError) {
  actor.new_with_initialiser(5000, fn(_subject) {
    let _ = io.println("request_worker: handling path=" <> work.request.path)
    let response = router.handle(work.context, work.request)
    let _ = io.println("request_worker: handled path=" <> work.request.path)
    actor.send(work.reply, response)
    Ok(actor.initialised(Nil))
  })
  |> actor.on_message(fn(state, _) { actor.continue(state) })
  |> actor.start
  |> result.map(fn(started) { actor.Started(pid: started.pid, data: Nil) })
}
