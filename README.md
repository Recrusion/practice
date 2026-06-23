# Practice — REST API Microservice (100% Gleam)

## 📋 Описание

**Practice** — это микросервис для управления пользователями, написанный **100% на Gleam** с поддержкой REST API.

### Технологический стек
- **Gleam 1.0+** — основной язык программирования  
- **Go Executor** — оркестратор для управления Gleam процессом
- **SQLite + Honker** — база данных с Single Table Design
- **Wisp 2.0** — веб-фреймворк для REST API
- **Erlang/OTP** — runtime и конкурентность

---

## 🚀 Быстрый старт

### Требования
```bash
# Проверить установку
gleam --version      # Gleam 1.0+
go version          # Go 1.22+
curl --version      # curl
```

### Запуск сервиса

```bash
# Вариант 1: На переднем плане (видны все логи)
bash run.sh

# Вариант 2: В фоне (логи в executor.log)
bash run.sh bg

# Вариант 3: На кастомном порте
PORT=9000 bash run.sh
```

Сервис будет доступен на `http://localhost:8081` (или `http://localhost:{PORT}`)

### Тестирование API

```bash
# Запустить полный набор тестов
bash test.sh

# С кастомным URL
API_URL=http://localhost:9000 bash test.sh
```

---

## 📡 REST API

### Создание пользователя
```bash
POST /api/v1/users
Content-Type: application/json

{
  "email": "user@example.com",
  "name": "John Doe"
}

# Ответ: 201 Created
{"id": "836c0000-..."}
```

### Получение пользователя
```bash
# По ID
GET /api/v1/users/{id}

# По Email
GET /api/v1/users/by-email/{email}

# Ответ: 200 OK
{
  "id": "836c0000-...",
  "email": "user@example.com",
  "name": "John Doe",
  "status": "active",
  "created_at": "2026-06-23T...",
  "updated_at": "2026-06-23T..."
}
```

### Список пользователей по статусу
```bash
GET /api/v1/users?status=active
GET /api/v1/users?status=blocked

# Ответ: 200 OK
{"items": [...]}
```

### Обновление пользователя
```bash
PUT /api/v1/users/{id}
Content-Type: application/json

{
  "name": "New Name",
  "status": "blocked"
}

# Ответ: 200 OK
{...updated user...}
```

### Удаление пользователя
```bash
DELETE /api/v1/users/{id}

# Ответ: 204 No Content
```

### Проверка здоровья
```bash
GET /health        # Проверить статус
GET /ready         # Проверить готовность
GET /metrics       # Метрики
GET /docs          # Swagger UI
GET /openapi.json  # OpenAPI spec
```

---

## 📁 Структура проекта

```
practice/
├── run.sh                  # Запуск сервиса (автоматическая сборка + старт)
├── test.sh                 # Тестирование API (8 тестовых сценариев)
├── README.md               # Этот файл (полная документация)
│
├── executor/               # Go executor (оркестратор)
│   ├── main.go
│   ├── practice-executor   # Скомпилированный бинарник
│   └── go.mod
│
├── src/practice/           # Gleam исходный код
│   ├── practice.gleam      # Точка входа
│   ├── config.gleam        # Конфигурация
│   ├── domain/             # Бизнес-логика
│   │   ├── user.gleam
│   │   ├── user_status.gleam
│   │   └── errors.gleam
│   ├── use_cases/          # Сценарии использования
│   │   └── user_service.gleam
│   ├── infrastructure/     # Техническая реализация
│   │   ├── http/
│   │   ├── honker/         # SQLite слой
│   │   └── otp/            # OTP процессы
│   └── utils/              # Утилиты
│       ├── uuid.gleam
│       ├── time.gleam
│       └── http_utils.gleam
│
├── test/
│   ├── practice_test.gleam # Unit-тесты (10 тестов)
│   └── integration/        # Интеграционные тесты
│
├── data/                   # Данные приложения (создается автоматически)
│   └── honker-localhost-8081.db
│
├── build/                  # Артефакты сборки (создается автоматически)
│   ├── dev/
│   └── packages/
│
├── gleam.toml             # Конфигурация Gleam проекта
└── manifest.toml          # Lockfile зависимостей
```

---

## 🔧 Как это работает

### Архитектура

1. **Go Executor** запускается с параметрами:
   ```
   PORT=8081 GLEAM_ARGS="run -m practice" ./executor/practice-executor
   ```

2. **Executor**:
   - Проверяет требования (Gleam, Go)
   - Собирает Gleam проект: `gleam build`
   - Собирает Go бинарник: `go build`
   - Запускает Gleam приложение как дочерний процесс

3. **Gleam приложение**:
   - Инициализирует OTP supervisor
   - Создает SQLite базу данных (data/honker-localhost-8081.db)
   - Запускает Wisp HTTP сервер на порте 8081
   - Слушает входящие REST запросы

4. **REST запросы**:
   - Маршрутизируются через `router.gleam`
   - Обрабатываются в `user_service.gleam`
   - Сохраняются в SQLite через `repository.gleam`
   - Возвращаются как JSON

### Single Table Design

Вся информация о пользователях хранится в одной таблице SQLite:

```sql
CREATE TABLE items (
  pk TEXT NOT NULL,        -- Partition Key (INDEX)
  sk TEXT NOT NULL,        -- Sort Key (ATTRIBUTE)
  payload TEXT NOT NULL,   -- JSON данные пользователя
  PRIMARY KEY (pk, sk)
);
```

**Примеры ключей:**
- `pk="USER#836c0000-...", sk="PROFILE"` — основная информация пользователя
- `pk="EMAIL#user@example.com", sk="USER#836c0000-..."` — индекс по email
- `pk="STATUS#active", sk="USER#836c0000-..."` — индекс по статусу

---

## 🧪 Примеры использования

### Сценарий 1: Локальная разработка

```bash
# Терминал 1: Запуск сервиса
cd practice
bash run.sh

# Терминал 2: Тестирование (после готовности сервиса)
bash test.sh
```

### Сценарий 2: Background режим

```bash
# Запуск в фоне
bash run.sh bg

# Мониторинг логов
tail -f executor.log

# Тестирование (другой терминал)
bash test.sh

# Остановка
kill $(lsof -t -i:8081)
```

### Сценарий 3: Несколько сервисов

```bash
# Сервис 1
PORT=8081 bash run.sh bg

# Сервис 2 (другой терминал)
PORT=8082 bash run.sh bg

# Тестирование обоих
bash test.sh
API_URL=http://localhost:8082 bash test.sh
```

### Пример cURL запроса

```bash
# Создать пользователя
curl -X POST http://localhost:8081/api/v1/users \
  -H "Content-Type: application/json" \
  -d '{"email":"user@test.com","name":"Test User"}'

# Получить пользователя
curl http://localhost:8081/api/v1/users/{id}

# Обновить статус
curl -X PUT http://localhost:8081/api/v1/users/{id} \
  -H "Content-Type: application/json" \
  -d '{"status":"blocked"}'

# Удалить
curl -X DELETE http://localhost:8081/api/v1/users/{id}
```

---

## 📊 Тестирование

### Unit-тесты (Gleam)

```bash
gleam test
```

Выполняет:
- Тесты кодирования/декодирования JSON
- Валидацию email и имена
- Логику статусов пользователей
- Операции с базой данных

### Integration-тесты (bash)

Скрипт `test.sh` проводит:

1. **Create User** — `POST /api/v1/users` → 201
2. **Get User** — `GET /api/v1/users/{id}` → 200
3. **Get by Email** — `GET /api/v1/users/by-email/{email}` → 200
4. **Update Status** — `PUT /api/v1/users/{id}` → 200
5. **List by Status** — `GET /api/v1/users?status=blocked` → 200
6. **Change Status** — `PUT /api/v1/users/{id}` → 200
7. **Delete** — `DELETE /api/v1/users/{id}` → 204
8. **Verify Delete** — `GET /api/v1/users/{id}` → 404

---

## 🐛 Troubleshooting

### Ошибка: Port already in use

```bash
# Найти и убить процесс
lsof -i :8081
kill -9 <PID>

# Или использовать другой порт
PORT=9000 bash run.sh
```

### Ошибка: gleam not found

```bash
# Установить Gleam
brew install gleam        # macOS
apt-get install gleam    # Linux
```

### Ошибка: go not found

```bash
# Установить Go 1.22+
brew install go          # macOS
apt-get install golang-go # Linux
```

### Сервис не запускается

```bash
# Проверить логи
tail -50 executor.log

# Проверить статус
ps aux | grep practice-executor

# Проверить порт
curl http://localhost:8081/health
```

---

## 🔐 Переменные окружения

```bash
PORT=8081              # Порт для HTTP сервера (по умолчанию 8081)
GLEAM_ARGS="run -m practice"  # Аргументы Gleam (обычно не менять)
WORK_DIR=/path/to/practice    # Рабочая директория (обычно автоматически)
```

### Установка переменных

```bash
export PORT=9000
bash run.sh

# Или inline
PORT=9000 bash run.sh
```

---

## 📚 Переделка с Erlang на Gleam (100%)

**Исходные Erlang модули:**
- `practice_uuid.erl` → `src/practice/utils/uuid.gleam` ✅
- `practice_time.erl` → `src/practice/utils/time.gleam` ✅
- `practice_http.erl` → `src/practice/utils/http_utils.gleam` ✅
- `practice_env.erl` → `src/practice/utils/env.gleam` ✅
- `practice_honker.erl` → `src/practice/infrastructure/database_init.gleam` ✅

**Статус:** Все модули переписаны на Gleam, Erlang кода нет.

---

## ✅ Project Status

| Компонент | Статус |
|-----------|--------|
| Компиляция | ✅ Gleam build успешна |
| API-тесты | ✅ 8/8 passed |
| Startup | ✅ Успешный старт |
| REST API | ✅ Все endpoints работают |
| Database | ✅ SQLite инициализируется |
| Документация | ✅ Полная |

---

## 🔗 Ссылки

- [Gleam Documentation](https://gleam.run/)
- [Wisp Web Framework](https://github.com/gleam-lang/wisp)
- [SQLite с sqlight](https://github.com/gleam-lang/sqlight)
- [Erlang/OTP](https://www.erlang.org/)
- [Single Table Design](https://www.alexdebrie.com/posts/dynamodb-single-table-design/)

---

**Последнее обновление:** 23 июня 2026 года
