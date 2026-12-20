# Домашнее задание к занятию 3 «Использование Ansible»

**Студент:** Ксения Волчица  
**Дата выполнения:** 20.12.2026

## Что делает playbook

Playbook `site.yml` состоит из трёх play:

1.  **Install Clickhouse** — устанавливает ClickHouse (версия 22.3.3.44) на хост из группы `clickhouse`, запускает сервер и создаёт базу данных `logs`.
2.  **Install Vector** — устанавливает Vector (версия 0.49.0) на хост из группы `vector`, деплоит конфигурацию из шаблона Jinja2 (`templates/vector_config.j2`) и перезапускает сервис при изменении конфига.
3.  **Install LightHouse** — устанавливает Nginx и статику LightHouse (из репозитория `VKCOM/lighthouse`) на хост из группы `lighthouse`, настраивает конфиг Nginx для открытия LightHouse.

## Инфраструктура (Yandex Cloud)

Созданы три ВМ в разных зонах доступности (из-за квот):

- `clickhouse-01` — `ru-central1-a`, IP `84.252.131.22`
- `vector-01` — `ru-central1-d`, IP `81.26.184.179`
- `lighthouse-01` — `ru-central1-e`, IP `217.198.169.95`

![Три ВМ](img/01-three-vms.png)
*Рис. 1: Список ВМ в Yandex Cloud (`yc compute instance list`).*

## Проверка доступности хостов

```bash
ansible -i inventory/prod.yml all -m ping
```

Все три хоста ответили pong.

![Ansible ping](img/02-ansible-ping.png)
*Рис. 2: Проверка доступности хостов (`ansible ... ping`).*

## Запуск playbook

```bash

ansible-playbook -i inventory/prod.yml site.yml
```

Результат: все три хоста выполнены успешно (failed=0).

![Запуск playbook](img/03-playbook-all.png)
*Рис. 3: Успешное выполнение playbook для всех трёх хостов.*

## Проверка LightHouse

Открыт веб-интерфейс LightHouse по адресу http://217.198.169.95.

![LightHouse в браузере](img/04-lighthouse-web.png)
*Рис. 4: Веб-интерфейс LightHouse.*

### ansible-lint

```bash

ansible-lint site.yml
```

Результат: Passed: 0 failure(s).

![ansible-lint](img/05-ansible-lint.png)
*Рис. 5: Вывод `ansible-lint` (`Passed: 0 failure(s)`).*

## Запуск с --check

```bash

ansible-playbook -i inventory/prod.yml site.yml --check
```

Результат: failed=0, changed=0, skipped=2 (задачи с command пропущены в check-режиме).

![ansible --check](img/06-ansible-check.png)
*Рис. 6: Вывод `ansible-playbook --check`.*

## Запуск с --diff

```bash

ansible-playbook -i inventory/prod.yml site.yml --diff
```

Результат: clickhouse-01 changed=1 (Start clickhouse server), lighthouse-01 changed=1, vector-01 changed=0.

![ansible --diff](img/07-ansible-diff.png)
*Рис. 7: Вывод `ansible-playbook --diff`.*

## Идемпотентность (повторный --diff)

```bash

ansible-playbook -i inventory/prod.yml site.yml --diff
```

Результат: clickhouse-01 changed=1 (перезапуск сервера — особенность command), vector-01 changed=0, lighthouse-01 changed=0. Идемпотентность подтверждена.

![ansible --diff идемпотентность](img/08-ansible-diff-idempotent.png)
*Рис. 8: Повторный запуск `--diff` (идемпотентность).*

## Удаление ресурсов

Все созданные ресурсы в Yandex Cloud удалены (ВМ, подсети, сеть).

![Ресурсы удалены](img/09-resources-deleted.png)
*Рис. 9: Все ресурсы удалены (`yc compute instance list` пуст).*

## Документация playbook

Полная документация playbook (переменные, теги, примеры запуска) находится в файле:

👉 [**PLAYBOOK_DOC.md**](PLAYBOOK_DOC.md)

## Ссылки на репозитории

GitHub: https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-03-yandex

GitLab: https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-03-yandex

