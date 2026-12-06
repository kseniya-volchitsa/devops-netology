# Домашнее задание к занятию «Введение в Terraform»

**Студент:** Ксения Волчица
**Дата выполнения:** 06.12.2026

## Чек-лист готовности

- [x] Установлен Terraform версии >= 1.12.0 (установлена v1.17.3).
- [x] Склонирован репозиторий с исходным кодом.
- [x] Установлен Docker.

## Задание 1

### 1. Версия Terraform

Установлена версия **1.17.3** (требование: >= 1.12.0). Установка производилась через зеркало Yandex Cloud, так как прямой доступ к `releases.hashicorp.com` заблокирован.

![terraform --version](img/01-terraform-version.png)

### 2. Инициализация проекта

В каталоге `01/src` выполнена команда `terraform init`. Провайдеры `kreuzwerker/docker` и `hashicorp/random` успешно загружены через зеркало, настроенное в `~/.terraformrc`.

![terraform init](img/02-terraform-init.png)

### 3. Анализ `.gitignore`

Согласно файлу `.gitignore`, личную и секретную информацию (логины, пароли, ключи, токены) допустимо сохранять в файле **`personal.auto.tfvars`** (или любом файле с расширением `*.auto.tfvars`). Terraform автоматически загружает переменные из таких файлов, а `.gitignore` исключает их из репозитория, предотвращая утечку секретов.

![.gitignore](img/03-gitignore.png)

### 4. Секрет из state-файла

При выполнении `terraform apply` был создан ресурс `random_password`. В state-файле (`terraform.tfstate`) секретное содержимое находится в ключе **`result`**.

**Конкретный ключ и его значение:**
- Ключ: `result`
- Значение: `lJvRH99MA4BEWd3L`

![Секрет в terraform.tfstate](img/04-tfstate-password.png)

### 5. Исправление намеренных ошибок

В файле `main.tf` был раскомментирован блок с ошибками. Вывод `terraform validate` до исправления:

![Ошибки валидации](img/05-validate-errors.png)

**Намеренные ошибки и их исправление:**

1. **Отсутствовало имя у ресурса `docker_image`**.
   - *Было:* `resource "docker_image" { ... }`
   - *Стало:* `resource "docker_image" "nginx" { ... }`
   - *Причина:* В Terraform у каждого ресурса должно быть два идентификатора: тип и имя. Без имени к ресурсу нельзя обратиться.

2. **Имя ресурса начиналось с цифры**.
   - *Было:* `resource "docker_container" "1nginx" { ... }`
   - *Стало:* `resource "docker_container" "nginx_container" { ... }`
   - *Причина:* Имена ресурсов в Terraform должны начинаться с буквы или подчеркивания.

3. **Неверная ссылка на ресурс и его атрибут**.
   - *Было:* `random_password.random_string_FAKE.resulT`
   - *Стало:* `random_password.random_string.result`
   - *Причина:* Опечатка в имени ресурса (`_FAKE`) и в названии атрибута (регистр букв `resulT` вместо `result`).

**Исправленный фрагмент кода:**

```hcl
resource "docker_image" "nginx" {
  name         = "nginx:latest"
  keep_locally = true
}

resource "docker_container" "nginx_container" {
  image = docker_image.nginx.image_id
  name  = "example_${random_password.random_string.result}"

  ports {
    internal = 80
    external = 9090
  }
}
```
После исправления terraform validate выдает Success! The configuration is valid.:

![Успешная валидация](img/06-validate-ok.png)

## 6. Запуск контейнера

После выполнения terraform apply -auto-approve был создан и запущен Docker-контейнер. Вывод docker ps:

![docker ps с nginx](img/07-docker-ps-nginx.png)

## 7. Переименование контейнера и флаг -auto-approve

Имя контейнера в коде было заменено на hello_world. После terraform apply -auto-approve контейнер был пересоздан:

![docker ps с hello_world](img/08-docker-ps-hello-world.png)

Опасность применения ключа -auto-approve:

Флаг -auto-approve отключает интерактивное подтверждение. Terraform применяет план изменений без показа его пользователю и без запроса yes. Если в конфигурации есть ошибка (например, случайно удалён ресурс, изменён критичный параметр или опечатка в имени), изменения будут применены немедленно и бесповоротно. Это может привести к удалению работающей инфраструктуры, простою сервиса или потере данных. В нашем случае видно, что изменение имени контейнера привело к его удалению и пересозданию — при -auto-approve это произошло без предварительного просмотра плана.

Зачем может пригодиться данный ключ:

Ключ -auto-approve необходим в автоматизированных CI/CD пайплайнах (GitHub Actions, GitLab CI, Jenkins и т.д.), где нет человека, который может ввести yes. Код в таких пайплайнах уже прошёл ревью и тесты, поэтому подтверждение считается избыточным. Также он удобен в скриптах и при выполнении цепочки команд, где не требуется ручное вмешательство. 

## 8. Удаление ресурсов

Выполнена команда terraform destroy -auto-approve. Все ресурсы удалены. Содержимое terraform.tfstate после удаления:

![terraform.tfstate после destroy](img/09-tfstate-after-destroy.png)

Массив "resources" пуст, что подтверждает удаление всех управляемых ресурсов.

## 9. Почему образ nginx:latest не был удалён?

Образ nginx:latest не был удалён, потому что в коде (main.tf) у ресурса docker_image явно указан параметр keep_locally = true:

```hcl
resource "docker_image" "nginx" {
  name         = "nginx:latest"
  keep_locally = true
}
```

Этот параметр сообщает Terraform, что Docker-образ нужно сохранить в локальном хранилище даже после выполнения terraform destroy.

Подтверждение из документации провайдера kreuzwerker/docker (ресурс docker_image):

    keep_locally (Boolean) If true, then the Docker image won't be deleted on destroy operation. If this is false, it will delete the image from the docker local storage on destroy operation.

Образ nginx:latest остался в локальном хранилище Docker:

![docker images с nginx:latest](img/10-docker-images-nginx.png)

## Задание 2* (Дополнительное)

**Важное примечание по выполнению:**
В процессе выполнения задания 2* возникли непреодолимые проблемы с подключением к ВМ по SSH с локальной машины (`Connection timed out`), что было вызвано инфраструктурными сбоями в Yandex Cloud (инциденты в зонах `ru-central1-a` и `ru-central1-b`). На форуме поддержки куратор подтвердил, что в текущих условиях создание ВМ через Terraform/CLI и последующее подключение по SSH часто приводит к проблемам, и рекомендовал поднимать ВМ вручную и использовать Cloud Shell. В связи с этим было принято решение выполнить задание через **Cloud Shell** (внутренний терминал Yandex Cloud), что позволило обойти сетевые проблемы и успешно завершить работу.

### 1. Создание ВМ
ВМ была создана вручную через веб-консоль Yandex Cloud (образ Ubuntu 22.04 LTS, зона `ru-central1-d`, с публичным IP).

![ВМ создана](img/11-vm-created.png)

### 2. Подключение к ВМ
Подключение выполнено через Cloud Shell с использованием пользователя `yc-user`:

![SSH подключение](img/11-vm-ssh-connected.png)

### 3. Установка Docker на ВМ
Внутри ВМ установлен Docker, проверка работоспособности:

![Docker на ВМ](img/12-vm-docker-installed.png)

### 4. Установка Terraform на ВМ
Установлен Terraform версии 1.17.3 через зеркало Yandex Cloud:

![Terraform на ВМ](img/13-vm-terraform-installed.png)

### 5. Настройка Terraform и запуск MySQL
Создан файл `main.tf` для запуска контейнера `mysql:8` с передачей секретных переменных через `random_password`. Выполнен `terraform apply`:

![Terraform apply для MySQL](img/14-mysql-terraform-apply.png)

### 6. Проверка секретных переменных
Внутри контейнера проверено наличие переменных окружения (`MYSQL_ROOT_PASSWORD`, `MYSQL_PASSWORD` и др.):

![Переменные окружения MySQL](img/15-mysql-env-vars.png)

### 7. Код конфигурации
Код `main.tf` для Задания 2*:

```hcl
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
    }
    random = {
      source  = "hashicorp/random"
    }
  }
  required_version = ">=1.12.0"
}

provider "docker" {}

resource "random_password" "root_password" {
  length  = 16
  special = true
}

resource "random_password" "user_password" {
  length  = 16
  special = true
}

resource "docker_container" "mysql" {
  image = "mysql:8"
  name  = "mysql_wordpress"

  ports {
    internal = 3306
    external = 3306
    ip       = "127.0.0.1"
  }

  env = [
    "MYSQL_ROOT_PASSWORD=${random_password.root_password.result}",
    "MYSQL_DATABASE=wordpress",
    "MYSQL_USER=wordpress",
    "MYSQL_PASSWORD=${random_password.user_password.result}",
    "MYSQL_ROOT_HOST=%"
  ]
}
```

## Задание 3* (Дополнительное)

В рамках задания требовалось установить OpenTofu (открытый форк Terraform) и попробовать выполнить тот же код, что и в Задании 1, но с помощью команды `tofu apply`.

### 1. Установка OpenTofu

Изначально была установлена версия OpenTofu **1.11.6**. Однако при запуске `tofu init` возникла ошибка `Unsupported OpenTofu Core version`, так как в коде `main.tf` задано ограничение `required_version = ">=1.12.0"`. OpenTofu, как и Terraform, строго проверяет это ограничение. Поэтому было принято решение установить более новую версию — **1.12.0**, которая соответствует требованию.

![Версия OpenTofu](img/16-tofu-version.png)

### 2. Настройка зеркала провайдеров для OpenTofu

При попытке выполнить `tofu init` возникла ошибка `403 Forbidden` при обращении к официальному реестру `registry.opentofu.org`. Это связано с блокировкой доступа для пользователей из России. 

Для обхода блокировки был создан конфигурационный файл `~/.tofurc`, который перенаправляет OpenTofu на зеркало Yandex Cloud (то же самое, что использовалось для Terraform в Задании 1):

```hcl
provider_installation {
  network_mirror {
    url = "https://terraform-mirror.yandexcloud.net/"
    include = ["registry.opentofu.org/*/*"]
  }
  direct {
    exclude = ["registry.opentofu.org/*/*"]
  }
}
```

После этого инициализация и применение прошли успешно. OpenTofu полностью совместим с синтаксисом Terraform и успешно создал те же ресурсы (Docker-образ и контейнер nginx).

![Запуск через OpenTofu](img/17-tofu-apply.png)

**Вывод:** Код из Задания 1 в папке 01/src работает без изменений при использовании OpenTofu версии >= 1.12.0.

#**Ссылки на репозитории с выполненными заданиями**

    GitHub: https://github.com/kseniya-volchitsa/devops-netology
    GitLab: https://gitlab.com/vol4ica13131313/devops-netology
