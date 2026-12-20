# Ansible Playbook: ClickHouse, Vector и LightHouse — Документация

## Оглавление

- [Описание](#описание)
- [Требования](#требования)
- [Переменные](#переменные)
- [Теги](#теги)
- [Запуск](#запуск)
- [Примеры](#примеры)
- [Проверка](#проверка)

## Описание

Playbook `site.yml` устанавливает и настраивает ClickHouse, Vector и LightHouse.

### Play 1: Install Clickhouse

Устанавливает ClickHouse (версия 22.3.3.44) на хост из группы `clickhouse`, запускает сервер и создаёт базу данных `logs`.

### Play 2: Install Vector

Устанавливает Vector (версия 0.49.0) на хост из группы `vector`, деплоит конфигурацию из шаблона Jinja2 (`templates/vector_config.j2`) и перезапускает сервис при изменении конфига.

### Play 3: Install LightHouse

Устанавливает Nginx и статику LightHouse (из репозитория `VKCOM/lighthouse`) на хост из группы `lighthouse`, настраивает конфиг Nginx для открытия LightHouse.

## Требования

- Ansible 2.19+
- Python 3.10+ на целевых хостах
- Доступ к репозиториям `packages.clickhouse.com`, `github.com/vectordotdev/vector`, `github.com/VKCOM/lighthouse`
- SSH-доступ к хостам (пользователь `yc-user`, ключ `~/.ssh/id_ed25519`)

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
| `vector_download_url` | string | `https://github.com/vectordotdev/vector/releases/download/v{{ vector_version }}/vector_{{ vector_version }}-1_amd64.deb` | URL для скачивания `.deb` пакета |
| `vector_config_dir` | string | `/etc/vector` | Директория для конфигурации Vector |

### LightHouse (`group_vars/lighthouse/vars.yml`)

| Переменная | Тип | Значение по умолчанию | Описание |
|---|---|---|---|
| `lighthouse_download_url` | string | `https://github.com/VKCOM/lighthouse/archive/refs/heads/master.tar.gz` | URL для скачивания архива LightHouse |
| `lighthouse_dir` | string | `/var/www/lighthouse` | Директория для статики LightHouse |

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

- name: Install LightHouse
  hosts: lighthouse
  tags: lighthouse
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

### Только LightHouse (если добавить тег)

```bash

ansible-playbook -i inventory/prod.yml site.yml --tags lighthouse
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
      ansible_host: 84.252.131.22
      ansible_user: yc-user
      ansible_ssh_private_key_file: ~/.ssh/id_ed25519
      ansible_ssh_common_args: '-o StrictHostKeyChecking=no'
vector:
  hosts:
    vector-01:
      ansible_host: 81.26.184.179
      ansible_user: yc-user
      ansible_ssh_private_key_file: ~/.ssh/id_ed25519
      ansible_ssh_common_args: '-o StrictHostKeyChecking=no'
lighthouse:
  hosts:
    lighthouse-01:
      ansible_host: 217.198.169.95
      ansible_user: yc-user
      ansible_ssh_private_key_file: ~/.ssh/id_ed25519
      ansible_ssh_common_args: '-o StrictHostKeyChecking=no'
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

clickhouse-client -q "SELECT 1"
```

Ожидаемый результат: 1.

### Vector

```bash

systemctl status vector
```
Ожидаемый результат: active (running).

### LightHouse

Откройте в браузере http://<IP_lighthouse_01> — должен открыться веб-интерфейс LightHouse.
