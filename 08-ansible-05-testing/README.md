# Домашнее задание к занятию 5 «Тестирование roles»

**Студент:** Ксения Волчица
**Дата выполнения:** 25.12.2026

## Что сделано

Подготовлено окружение для тестирования ролей (molecule + драйверы docker/podman).
Для роли vector-role создан сценарий molecule (docker), добавлены дистрибутивы
oraclelinux:8 и ubuntu:latest, роль протестирована и исправлена для обеих ОС,
добавлены assert в verify.yml. Настроен tox-запуск тестов в контейнере
aragast/netology с python 3.7 и 3.9, создан облегчённый сценарий с драйвером
molecule_podman.

## Структура

08-ansible-05-testing/
├── roles/
│   ├── clickhouse/        # запуск molecule test -s ubuntu_xenial (п.1)
│   └── vector-role/
│       ├── molecule/
│       │   ├── default/   # сценарий docker (oraclelinux:8, ubuntu:latest)
│       │   └── podman/    # облегчённый сценарий molecule_podman
│       ├── tox.ini
│       ├── tox-requirements.txt
│       └── README.md
└── README.md

## Ход работы

### Подготовка
- Директория задания создана, роли скопированы из прошлого ДЗ — [скрин](img/01-folder-structure.png)
- Molecule установлен через pipx: molecule 26.12.0, драйверы docker 2.1.0 и podman 2.0.3 — [скрин](img/02-molecule-version.png)
- Образ aragast/netology:latest скачан — [скрин](img/03-docker-pull.png)

### Molecule
- Запуск molecule test -s ubuntu_xenial в clickhouse-role (ошибка валидации molecule.yml — ожидаемо) — [скрин](img/04-molecule-test-clickhouse.png)
- Сценарий default создан через molecule init scenario, настроен docker-драйвер — [скрин](img/05-molecule-init-vector.png)
- Установка коллекций (community.docker, ansible.posix, containers.podman) — [скрин](img/07-collections-install.png)
- Ошибки по пути: контейнеры без python3 (исправлено в create.yml), отсутствие переменной в verify.yml (исправлено) — [скрин](img/06-molecule-test-error.png)
- Прогон converge на двух инстансах (oraclelinux:8, ubuntu:latest) — [скрин](img/08-molecule-test-vector.png)
- Полный прогон: DETAILS — все этапы Successful, SCENARIO RECAP: successful=7, failed=0 — [скрины](img/09-molecule-test-success.png), [verify](img/09-molecule-verify-pass.png)

### Tox
- Первый прогон tox в контейнере aragast/netology (python 3.7 и 3.9, ansible 2.10 и 3.0): py37-окружения отработали и упали на несуществующем сценарии compatibility, py39 — на таймаутах pypi — [скрин](img/11-tox-first-run.png)
- Создан облегчённый сценарий molecule_podman (ubuntu:22.04, один инстанс), tox.ini переписан на molecule test -s podman
- Для работы сценария в чистом контейнере добавлен prepare: python3, ca-certificates, sudo — [скрин](img/12-tox-success.png)
- Финальный прогон: все 4 окружения successful — [скрин](img/12-tox-success.png)

## Теги
- Molecule (сценарий docker для vector-role): [`v1.0.0`](https://github.com/kseniya-volchitsa/devops-netology/releases/tag/v1.0.0) — [скрин](img/10-tag-v1.0.0.png)
- Tox (облегчённый сценарий molecule_podman + tox.ini): `v1.1.0`

## Ссылки на репозитории в github

- **ДЗ:** https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-05-testing
- **vector-role:** https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-05-testing/roles/vector-role

## Ссылки на репозитории в gitlab

- **ДЗ:** https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-05-testing
- **vector-role:** https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-05-testing/roles/vector-role
