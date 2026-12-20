# Домашнее задание к занятию 1 «Введение в Ansible»

**Студент:** Ксения Волчица  
**Дата выполнения:** 20.12.2026

## Подготовка

- Установлен Ansible (версия 2.19).
- Создан репозиторий на GitHub.
- Playbook склонирован из репозитория `netology-code/08-ansible-01-base_02.25`.

## Основная часть

### 1. Запуск playbook на `test.yml`

```bash
ansible-playbook -i inventory/test.yml site.yml
```
Результат: для localhost выведено ansible_distribution: Debian и some_fact: 12.


![test playbook](img/01-test-playbook.png)
*Рис. 1: Запуск playbook на `test.yml` (`some_fact: 12`).*

### 2. Изменение значения в group_vars/all/examp.yml

Найдено значение 12 в group_vars/all/examp.yml, заменено на all default fact.

![group_vars all](img/02-group-vars-all.png)
*Рис. 2: `group_vars/all/examp.yml` с `some_fact: "all default fact"`.*

### 3. Docker-окружение для prod.yml

Созданы контейнеры ubuntu (ubuntu:22.04) и centos7 (pycontribs/fedora) с sleep infinity, установлен Python.

![docker containers](img/03-docker-containers.png)
*Рис. 3: Контейнеры `centos7` и `ubuntu`.*

![python in containers](img/03b-python-in-containers.png)
*Рис. 4: Python в контейнерах (3.9.2 и 3.10.12).*

### 4. Запуск playbook на prod.yml

```bash

ansible-playbook -i inventory/prod.yml site.yml
```

Результат: centos7 → some_fact: "el", ubuntu → some_fact: "deb".

![prod playbook](img/04-prod-playbook.png)
*Рис. 5: Запуск playbook на `prod.yml` (до изменения `group_vars`).*

### 5. Добавление фактов в group_vars/deb и group_vars/el

В group_vars/deb/examp.yml установлено some_fact: "deb default fact", в group_vars/el/examp.yml — some_fact: "el default fact".

Результат: после повторного запуска centos7 → el default fact, ubuntu → deb default fact.

![prod playbook updated](img/05-prod-playbook-updated.png)
*Рис. 6: Запуск playbook на `prod.yml` после изменения `group_vars`.*

### 6. Шифрование ansible-vault

Файлы group_vars/deb/examp.yml и group_vars/el/examp.yml зашифрованы паролем netology:
```bash

ansible-vault encrypt group_vars/deb/examp.yml
ansible-vault encrypt group_vars/el/examp.yml
```

![vault encrypted](img/06-vault-encrypted.png)
*Рис. 7: Зашифрованный `group_vars/deb/examp.yml`.*

### 7. Запуск playbook с зашифрованными файлами
```bash

ansible-playbook -i inventory/prod.yml site.yml --ask-vault-pass
```

При запуске запрошен пароль netology. Playbook выполнился успешно.

![prod playbook vault](img/07-prod-playbook-vault.png)
*Рис. 8: Запуск playbook с `--ask-vault-pass`.*

### 8. Список плагинов подключения (ansible-doc)

```bash

ansible-doc -t connection -l
```

Для работы на control node подходит плагин ansible.builtin.local (execute on controller).

![ansible-doc connection](img/08-ansible-doc-connection.png)
*Рис. 9: Список плагинов подключения (`ansible-doc -t connection -l`).*

### 9. Группа local в prod.yml

В inventory/prod.yml добавлена группа local с хостом localhost и ansible_connection: local.

### 10. Запуск playbook с группой local

```bash

ansible-playbook -i inventory/prod.yml site.yml --ask-vault-pass
```

Результат: centos7 → el default fact, ubuntu → deb default fact, localhost → all default fact.

![prod playbook with local](img/09-prod-playbook-with-local.png)
*Рис. 10: Запуск playbook с группой `local` (три хоста).*

### Вывод

В ходе выполнения задания освоены основы Ansible: работа с inventory, group_vars, ansible-vault, запуск playbook на разных окружениях (local, docker), шифрование переменных.


## Ссылки на репозитории

GitHub: https://github.com/kseniya-volchitsa/devops-netology/tree/master/08-ansible-01-base_02.25

GitLab: https://gitlab.com/vol4ica13131313/devops-netology/-/tree/master/08-ansible-01-base_02.25
