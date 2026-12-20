# Домашнее задание к занятию 2 «Работа с Playbook»

**Студент:** Ксения Волчица  
**Дата выполнения:** 20.12.2026

## Что делает playbook

Playbook `site.yml` состоит из двух play:

1.  **Install Clickhouse** — устанавливает ClickHouse (версия 22.3.3.44) на хост из группы `clickhouse`, запускает сервер и создаёт базу данных `logs`.
2.  **Install Vector** — устанавливает Vector (версия 0.49.0) на хост из группы `vector`, деплоит конфигурацию из шаблона Jinja2 (`templates/vector_config.j2`) и перезапускает сервис при изменении конфига.

### Параметры (group_vars)

**`group_vars/clickhouse/vars.yml`:**
- `clickhouse_version` — версия ClickHouse (по умолчанию `22.3.3.44`).
- `clickhouse_packages` — список пакетов (`clickhouse-client`, `clickhouse-server`, `clickhouse-common-static`).

**`group_vars/vector/vars.yml`:**
- `vector_version` — версия Vector (по умолчанию `0.49.0`).
- `vector_arch` — архитектура (`x86_64`).
- `vector_download_url` — URL для скачивания RPM-пакета.
- `vector_config_dir` — директория для конфигурации (`/etc/vector`).

### Теги

В playbook теги не используются (можно добавить, например, `tags: clickhouse` и `tags: vector` для выборочного запуска).

### Запуск

```bash
ansible-playbook -i inventory/prod.yml site.yml
```

### Подготовка окружения

Созданы Docker-контейнеры clickhouse-01 и vector-01 на образе pycontribs/fedora (Python 3.9.2).

![docker containers](img/01-docker-containers.png)
*Рис. 1: Контейнеры `clickhouse-01` и `vector-01` (Python 3.9.2).*

### Проверка ClickHouse

![clickhouse working](img/02a-clickhouse-working.png)
*Рис. 2: Проверка ClickHouse (`clickhouse-client -q "SELECT 1"` → `1`).*

### Установка ClickHouse

![clickhouse install](img/02-clickhouse-install.png)
*Рис. 3: Установка ClickHouse (`ansible-playbook`, `failed=0`).*

### Проверка Vector

![vector working](img/03-vector-working.png)
*Рис. 4: Запуск Vector (`Vector has started`, логи `demo_logs`).*

### Задание 5: ansible-lint

![ansible-lint](img/04-ansible-lint.png)
*Рис. 5: Вывод `ansible-lint` (`Passed: 0 failure(s)`).*

### Задание 6: --check

![ansible-check](img/05-ansible-check.png)
*Рис. 6: Вывод `ansible-playbook --check`.*

### Задание 7: --diff

![ansible-diff](img/06-ansible-diff.png)
*Рис. 7: Вывод `ansible-playbook --diff`.*

### Задание 8: Идемпотентность

![ansible-diff-idempotent](img/07-ansible-diff-idempotent.png)
*Рис. 8: Повторный запуск `--diff` (идемпотентность).*

### Задание 9: Документация playbook

Полная документация playbook (описание, переменные, теги, примеры запуска) находится в отдельном файле:

👉 [**PLAYBOOK_DOC.md**](PLAYBOOK_DOC.md)

### Ссылки на репозитории

GitHub: https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-02-playbook_02.25

GitLab: https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-02-playbook_02.25
