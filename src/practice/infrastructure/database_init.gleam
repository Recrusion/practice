import gleam/result

pub fn init_database(
  db_path: String,
  _extension_path: String,
) -> Result(Nil, String) {
  let ensure_dir_result = erlang_ensure_dir(db_path)
  use _ <- result.try(ensure_dir_result)

  Ok(Nil)
}

@external(erlang, "filelib", "ensure_dir")
fn erlang_ensure_dir_internal(path: String) -> Result(Nil, Nil)

fn erlang_ensure_dir(db_path: String) -> Result(Nil, String) {
  let _ = erlang_ensure_dir_internal(db_path)
  Ok(Nil)
}
