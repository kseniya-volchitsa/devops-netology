# Ansible Playbook: ClickHouse, Vector и LightHouse

## Описание

Playbook `site.yml` состоит из трёх play, каждый использует соответствующую роль:

1.  **Install Clickhouse** — роль `clickhouse` (из `requirements.yml`).
2.  **Install Vector** — роль `vector-role`.
3.  **Install LightHouse** — роль `lighthouse-role`.

## Требования

- Ansible 2.19+
- Python 3.10+ на целевых хостах
- Доступ к репозиториям `packages.clickhouse.com`, `github.com/vectordotdev/vector`, `github.com/VKCOM/lighthouse`
- SSH-доступ к хостам

## Запуск

```bash
ansible-playbook -i inventory/prod.yml site.yml
```

## Роли

- [**clickhouse**](roles/clickhouse/README.md) — роль ClickHouse (из `requirements.yml`).
- [**vector-role**](roles/vector-role/README.md) — локальная роль для Vector.
- [**lighthouse-role**](roles/lighthouse-role/README.md) — локальная роль для LightHouse.

## Зависимости

 `requirements.yml` — роль clickhouse (версия 1.13).
