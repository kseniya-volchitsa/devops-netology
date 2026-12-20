# Ansible Playbook: ClickHouse и Vector — Документация

## Оглавление

- [Описание](#описание)
- [Требования](#требования)
- [Переменные](#переменные)
- [Теги](#теги)
- [Запуск](#запуск)
- [Примеры](#примеры)
- [Проверка](#проверка)

## Описание

Playbook `site.yml` устанавливает и настраивает ClickHouse и Vector.

### Play 1: Install Clickhouse

Устанавливает ClickHouse (версия 22.3.3.44) на хост из группы `clickhouse`, запускает сервер и создаёт базу данных `logs`.

### Play 2: Install Vector

Устанавливает Vector (версия 0.49.0) на хост из группы `vector`, деплоит конфигурацию из шаблона Jinja2 (`templates/vector_config.j2`) и перезапускает сервис при изменении конфига.

## Требования

- Ansible 2.19+
- Python 3.9+ на целевых хостах
- Доступ к репозиториям `packages.clickhouse.com` и `packages.timber.io`
- Docker (для `ansible_connection: docker`)

## Переменные

### ClickHouse (`group_vars/clickhouse/vars.yml`)

| Переменная | Тип | Значение по умолчанию | Описание |
|---|---|---|---|
| `clickhouse_version` | string | `22.3.3.44` | Версия ClickHouse |
| `clickhouse_packages` | list | `[clickhouse-client, clickhouse-server, clickhouse-common-static]` | Список пакетов для установки |

### Vector (`group_vars/vector/vars.yml`)

| Переменная | Тип | Значение по умолчанию | Описание |
|---|---|---|---|
| `vector_version` | string | `0.49.0` | Версия Vector |
| `vector_arch` | string | `x86_64` | Архитектура |
| `vector_download_url` | string | `https://packages.timber.io/vector/{{ vector_version }}/vector-{{ vector_version }}-1.{{ vector_arch }}.rpm` | URL RPM-пакета |
| `vector_config_dir` | string | `/etc/vector` | Директория конфигурации Vector |

## Теги

В текущей версии playbook теги не используются. Для выборочного запуска можно добавить:

```yaml
- name: Install Clickhouse
  hosts: clickhouse
  tags: clickhouse
  ...

- name: Install Vector
  hosts: vector
  tags: vector
  ...
```

## Запуск

### Полный запуск

```bash

ansible-playbook -i inventory/prod.yml site.yml
```

### Только ClickHouse (если добавить тег)

```bash

ansible-playbook -i inventory/prod.yml site.yml --tags clickhouse
```

### Только Vector (если добавить тег)

```bash

ansible-playbook -i inventory/prod.yml site.yml --tags vector
```

### Проверка (--check)

```bash

ansible-playbook -i inventory/prod.yml site.yml --check
```

### Diff (--diff)

```bash

ansible-playbook -i inventory/prod.yml site.yml --diff
```

## Примеры

### Пример inventory (inventory/prod.yml)

```yaml

---
clickhouse:
  hosts:
    clickhouse-01:
      ansible_connection: docker
vector:
  hosts:
    vector-01:
      ansible_connection: docker
```

### Пример конфига Vector (templates/vector_config.j2)

```toml

[sources.my_source_id]
type = "demo_logs"
format = "json"
interval = 1.0

[sinks.my_sink_id]
type = "console"
inputs = ["my_source_id"]
encoding.codec = "json"
```

## Проверка

### ClickHouse

```bash

docker exec clickhouse-01 clickhouse-client -q "SELECT 1"
```

Ожидаемый результат: 1.

### Vector

```bash

docker exec vector-01 vector --config /etc/vector/vector.toml
```

Ожидаемый результат: Vector has started, логи demo_logs.
