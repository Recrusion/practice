import gleam/erlang/process.{type Subject}
import practice/infrastructure/http/context.{type AppContext}
import practice/infrastructure/http/router.{type RequestContext}
import wisp.{type Response}

pub type Work {
  Work(
    context: AppContext,
    request: RequestContext,
    reply: Subject(Response),
  )
}
