# Домашнее задание к занятию 4 «Работа с roles»

**Студент:** Ксения Волчица  
**Дата выполнения:** 21.12.2026

## Что сделано

Playbook из ДЗ 3 разбит на отдельные роли:

- `roles/clickhouse` — роль ClickHouse (скачана через `ansible-galaxy` из `requirements.yml`).
- `roles/vector-role` — локальная роль для Vector.
- `roles/lighthouse-role` — локальная роль для LightHouse.

Playbook `site.yml` переработан на использование ролей.

## Структура проекта

```text
08-ansible-04-role/
├── inventory/
├── roles/
│   ├── clickhouse/
│   ├── lighthouse-role/
│   └── vector-role/
├── site.yml
├── requirements.yml
├── README.md
└── PLAYBOOK_DOC.md
```

## Документация playbook

Полная документация playbook (описание ролей, переменные, примеры запуска) находится в отдельном файле:

👉 [**PLAYBOOK_DOC.md**](PLAYBOOK_DOC.md)

## Документация ролей

- [**clickhouse**](roles/clickhouse/README.md) — роль ClickHouse (из `requirements.yml`).
- [**vector-role**](roles/vector-role/README.md) — локальная роль для Vector.
- [**lighthouse-role**](roles/lighthouse-role/README.md) — локальная роль для LightHouse.

## Ссылки на репозитории в github

- **Playbook:** https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-04-role
- **vector-role:** https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-04-role/roles/vector-role
- **lighthouse-role:** https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-04-role/roles/lighthouse-role

## Ссылки на репозитории в gitlab

- **Playbook:** https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-04-role
- **vector-role:** https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-04-role/roles/vector-role
- **lighthouse-role:** https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-04-role/roles/lighthouse-role
