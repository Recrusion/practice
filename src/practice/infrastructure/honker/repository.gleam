import gleam/dynamic/decode
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import practice/domain/errors.{type DomainError, AlreadyExists, NotFound}
import practice/domain/user
import practice/domain/user_status
import practice/infrastructure/honker/connection
import practice/infrastructure/honker/keys
import practice/infrastructure/honker/repository_codec as codec
import practice/utils/time as time_util
import practice/utils/uuid as uuid_util
import sqlight

pub fn create(
  conn: connection.HonkerConnection,
  input: user.CreateUserInput,
) -> Result(user.User, DomainError) {
  connection.transaction(conn, fn(conn) {
    let email = string.lowercase(string.trim(input.email))
    let name = string.trim(input.name)

    use _ <- result.try(ensure_email_available(conn, email))
    let id = uuid_util.v4()
    let now = time_util.now_rfc3339()
    let created_user =
      user.User(
        id:,
        email:,
        name:,
        status: user_status.default(),
        created_at: now,
        updated_at: now,
      )
    let payload = codec.encode_user(created_user)

    use _ <- result.try(insert_index(
      conn,
      keys.user_pk(id),
      keys.profile_sk(),
      payload,
    ))
    use _ <- result.try(insert_index(
      conn,
      keys.email_pk(email),
      keys.email_sk(id),
      payload,
    ))
    use _ <- result.try(insert_index(
      conn,
      keys.status_pk(created_user.status),
      keys.status_sk(id),
      payload,
    ))

    Ok(created_user)
  })
}

pub fn get_by_id(
  conn: connection.HonkerConnection,
  id: String,
) -> Result(user.User, DomainError) {
  use payload <- result.try(fetch_row(conn, keys.user_pk(id), keys.profile_sk()))
  codec.decode_user(payload)
}

pub fn get_by_email(
  conn: connection.HonkerConnection,
  email: String,
) -> Result(user.User, DomainError) {
  let email = string.lowercase(string.trim(email))
  use payload <- result.try(fetch_by_partition_key(conn, keys.email_pk(email)))
  codec.decode_user(payload)
}

pub fn list_by_status(
  conn: connection.HonkerConnection,
  status: user_status.UserStatus,
) -> Result(List(user.User), DomainError) {
  use rows <- result.try(connection.query(
    conn,
    "SELECT payload FROM items WHERE pk = ? AND sk LIKE 'USER#%'",
    [sqlight.text(keys.status_pk(status))],
    payload_decoder(),
  ))
  list.try_map(rows, codec.decode_user)
}

pub fn update(
  conn: connection.HonkerConnection,
  id: String,
  input: user.UpdateUserInput,
) -> Result(user.User, DomainError) {
  connection.transaction(conn, fn(conn) {
    use current <- result.try(get_by_id(conn, id))
    let name = case input.name {
      option.Some(value) -> string.trim(value)
      option.None -> current.name
    }
    let status = option.unwrap(input.status, current.status)
    let updated =
      user.User(..current, name:, status:, updated_at: time_util.now_rfc3339())
    let payload = codec.encode_user(updated)

    use _ <- result.try(update_index(
      conn,
      keys.user_pk(id),
      keys.profile_sk(),
      payload,
    ))

    use _ <- result.try(case current.status != status {
      True -> {
        use _ <- result.try(delete_index(
          conn,
          keys.status_pk(current.status),
          keys.status_sk(id),
        ))
        insert_index(conn, keys.status_pk(status), keys.status_sk(id), payload)
      }
      False -> Ok(Nil)
    })

    use _ <- result.try(update_index(
      conn,
      keys.email_pk(current.email),
      keys.email_sk(id),
      payload,
    ))
    use _ <- result.try(update_index(
      conn,
      keys.status_pk(status),
      keys.status_sk(id),
      payload,
    ))

    Ok(updated)
  })
}

pub fn delete(
  conn: connection.HonkerConnection,
  id: String,
) -> Result(Nil, DomainError) {
  connection.transaction(conn, fn(conn) {
    use found_user <- result.try(get_by_id(conn, id))

    use _ <- result.try(delete_index(conn, keys.user_pk(id), keys.profile_sk()))
    use _ <- result.try(delete_index(
      conn,
      keys.email_pk(found_user.email),
      keys.email_sk(id),
    ))
    use _ <- result.try(delete_index(
      conn,
      keys.status_pk(found_user.status),
      keys.status_sk(id),
    ))

    Ok(Nil)
  })
}

fn insert_index(
  conn: connection.HonkerConnection,
  pk: String,
  sk: String,
  payload: String,
) -> Result(Nil, DomainError) {
  connection.exec(conn, "INSERT INTO items (pk, sk, payload) VALUES (?, ?, ?)", [
    sqlight.text(pk),
    sqlight.text(sk),
    sqlight.text(payload),
  ])
}

fn update_index(
  conn: connection.HonkerConnection,
  pk: String,
  sk: String,
  payload: String,
) -> Result(Nil, DomainError) {
  connection.exec(conn, "UPDATE items SET payload = ? WHERE pk = ? AND sk = ?", [
    sqlight.text(payload),
    sqlight.text(pk),
    sqlight.text(sk),
  ])
}

fn delete_index(
  conn: connection.HonkerConnection,
  pk: String,
  sk: String,
) -> Result(Nil, DomainError) {
  connection.exec(conn, "DELETE FROM items WHERE pk = ? AND sk = ?", [
    sqlight.text(pk),
    sqlight.text(sk),
  ])
}

fn ensure_email_available(
  conn: connection.HonkerConnection,
  email: String,
) -> Result(Nil, DomainError) {
  case fetch_by_partition_key(conn, keys.email_pk(email)) {
    Ok(_) -> Error(AlreadyExists)
    Error(NotFound) -> Ok(Nil)
    Error(error) -> Error(error)
  }
}

fn fetch_row(
  conn: connection.HonkerConnection,
  pk: String,
  sk: String,
) -> Result(String, DomainError) {
  use row <- result.try(connection.query_one(
    conn,
    "SELECT payload FROM items WHERE pk = ? AND sk = ?",
    [sqlight.text(pk), sqlight.text(sk)],
    payload_decoder(),
  ))
  case row {
    option.Some(payload) -> Ok(payload)
    option.None -> Error(NotFound)
  }
}

fn fetch_by_partition_key(
  conn: connection.HonkerConnection,
  pk: String,
) -> Result(String, DomainError) {
  use row <- result.try(connection.query_one(
    conn,
    "SELECT payload FROM items WHERE pk = ? LIMIT 1",
    [sqlight.text(pk)],
    payload_decoder(),
  ))
  case row {
    option.Some(payload) -> Ok(payload)
    option.None -> Error(NotFound)
  }
}

fn payload_decoder() -> decode.Decoder(String) {
  decode.at([0], decode.string)
}
