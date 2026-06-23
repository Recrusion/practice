import gleam/erlang/process as process
import gleam/float
import gleam/int
import gleam/otp/actor
import gleam/otp/supervision
import gleam/result

pub type Metrics {
  Metrics(
    http_requests_total: Int,
    http_request_duration_ms_sum: Int,
    http_request_duration_ms_count: Int,
    read_requests_total: Int,
    write_requests_total: Int,
  )
}

pub type Message {
  RecordRequest(kind: RequestKind, status_code: Int, duration_ms: Int)
  Snapshot(process.Subject(String))
}

pub type RequestKind {
  Read
  Write
  Other
}

pub type MetricsProcess {
  MetricsProcess(subject: process.Subject(Message))
}

pub fn create_name() -> process.Name(Message) {
  process.new_name("practice_metrics")
}

pub fn start() -> Result(actor.Started(MetricsProcess), actor.StartError) {
  start_named(create_name())
}

pub fn start_named(
  actor_name: process.Name(Message),
) -> Result(actor.Started(MetricsProcess), actor.StartError) {
  let initial =
    Metrics(
      http_requests_total: 0,
      http_request_duration_ms_sum: 0,
      http_request_duration_ms_count: 0,
      read_requests_total: 0,
      write_requests_total: 0,
    )

  actor.new(initial)
  |> actor.on_message(handle_message)
  |> actor.named(actor_name)
  |> actor.start
  |> result.map(fn(started) {
    actor.Started(
      pid: started.pid,
      data: MetricsProcess(subject: started.data),
    )
  })
}

pub fn supervised(
  actor_name: process.Name(Message),
) -> supervision.ChildSpecification(MetricsProcess) {
  supervision.worker(fn() { start_named(actor_name) })
}

pub fn get_by_name(actor_name: process.Name(Message)) -> MetricsProcess {
  MetricsProcess(subject: process.named_subject(actor_name))
}

pub fn record(
  metrics: MetricsProcess,
  kind: RequestKind,
  status_code: Int,
  duration_ms: Int,
) -> Nil {
  actor.send(
    metrics.subject,
    RecordRequest(kind:, status_code:, duration_ms:),
  )
}

pub fn render(metrics: MetricsProcess) -> String {
  actor.call(metrics.subject, 5000, fn(reply) { Snapshot(reply) })
}

fn handle_message(
  metrics: Metrics,
  message: Message,
) -> actor.Next(Metrics, Message) {
  case message {
    RecordRequest(kind, _status_code, duration_ms) -> {
      let metrics =
        Metrics(
          http_requests_total: metrics.http_requests_total + 1,
          http_request_duration_ms_sum:
            metrics.http_request_duration_ms_sum + duration_ms,
          http_request_duration_ms_count:
            metrics.http_request_duration_ms_count + 1,
          read_requests_total: case kind {
            Read -> metrics.read_requests_total + 1
            _ -> metrics.read_requests_total
          },
          write_requests_total: case kind {
            Write -> metrics.write_requests_total + 1
            _ -> metrics.write_requests_total
          },
        )
      actor.continue(metrics)
    }
    Snapshot(reply) -> {
      actor.send(reply, to_prometheus(metrics))
      actor.continue(metrics)
    }
  }
}

fn to_prometheus(metrics: Metrics) -> String {
  let avg = case metrics.http_request_duration_ms_count {
    0 -> 0.0
    _ ->
      int.to_float(metrics.http_request_duration_ms_sum)
      /. int.to_float(metrics.http_request_duration_ms_count)
  }

  "
# HELP practice_http_requests_total Total HTTP requests
# TYPE practice_http_requests_total counter
practice_http_requests_total "
    <> int.to_string(metrics.http_requests_total)
    <> "
# HELP practice_http_request_duration_ms_avg Average HTTP request duration in ms
# TYPE practice_http_request_duration_ms_avg gauge
practice_http_request_duration_ms_avg "
    <> float.to_string(avg)
    <> "
# HELP practice_read_requests_total Total read HTTP requests
# TYPE practice_read_requests_total counter
practice_read_requests_total "
    <> int.to_string(metrics.read_requests_total)
    <> "
# HELP practice_write_requests_total Total write HTTP requests
# TYPE practice_write_requests_total counter
practice_write_requests_total "
    <> int.to_string(metrics.write_requests_total)
    <> "
"
}
