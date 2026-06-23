import practice/utils/time
import practice/utils/uuid

pub fn new_request_id() -> String {
  uuid.v4()
}

pub fn monotonic_ms() -> Int {
  time.monotonic_ms()
}
