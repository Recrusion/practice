import gleam/dynamic/decode
import gleam/list
import gleam/option
import gleam/result
import practice/config
import practice/domain/errors.{type DomainError, StorageError}
import practice/infrastructure/database_init
import sqlight.{type Connection}

pub type HonkerConnection {
  HonkerConnection(connection: Connection, path: String)
}

pub fn open(path: String) -> Result(HonkerConnection, DomainError) {
  let extension_path = config.honker_extension_path()
  use _ <- result.try(case database_init.init_database(path, extension_path) {
    Ok(Nil) -> Ok(Nil)
    Error(message) -> Error(StorageError(message))
  })
  case sqlight.open("file:" <> path <> "?mode=rwc") {
    Ok(connection) -> {
      case ensure_schema(connection) {
        Ok(_) -> Ok(HonkerConnection(connection:, path:))
        Error(error) -> Error(StorageError(sqlight_error(error)))
      }
    }
    Error(error) -> Error(StorageError(sqlight_error(error)))
  }
}

fn ensure_schema(connection: sqlight.Connection) -> Result(Nil, sqlight.Error) {
  let schema_sql =
    "CREATE TABLE IF NOT EXISTS items (
    pk TEXT NOT NULL,
    sk TEXT NOT NULL,
    payload TEXT NOT NULL,
    PRIMARY KEY (pk, sk)
    );"

  case
    sqlight.query(
      schema_sql,
      on: connection,
      with: [],
      expecting: decode.dynamic,
    )
  {
    Ok(_) -> Ok(Nil)
    Error(error) -> Error(error)
  }
}

pub fn transaction(
  conn: HonkerConnection,
  callback: fn(HonkerConnection) -> Result(a, DomainError),
) -> Result(a, DomainError) {
  use _ <- result.try(exec(conn, "BEGIN IMMEDIATE", []))
  case callback(conn) {
    Ok(value) -> {
      use _ <- result.try(exec(conn, "COMMIT", []))
      Ok(value)
    }
    Error(error) -> {
      let _ = exec(conn, "ROLLBACK", [])
      Error(error)
    }
  }
}

pub fn exec(
  conn: HonkerConnection,
  sql: String,
  args: List(sqlight.Value),
) -> Result(Nil, DomainError) {
  case
    sqlight.query(
      sql,
      on: conn.connection,
      with: args,
      expecting: decode.dynamic,
    )
  {
    Ok(_) -> Ok(Nil)
    Error(error) -> Error(StorageError(sqlight_error(error)))
  }
}

pub fn query(
  conn: HonkerConnection,
  sql: String,
  args: List(sqlight.Value),
  decoder: decode.Decoder(a),
) -> Result(List(a), DomainError) {
  case sqlight.query(sql, on: conn.connection, with: args, expecting: decoder) {
    Ok(rows) -> Ok(rows)
    Error(error) -> Error(StorageError(sqlight_error(error)))
  }
}

pub fn query_one(
  conn: HonkerConnection,
  sql: String,
  args: List(sqlight.Value),
  decoder: decode.Decoder(a),
) -> Result(option.Option(a), DomainError) {
  use rows <- result.try(query(conn, sql, args, decoder))
  Ok(option.from_result(list.first(rows)))
}

fn sqlight_error(error: sqlight.Error) -> String {
  case error {
    sqlight.SqlightError(_, message, _) -> message
  }
}
