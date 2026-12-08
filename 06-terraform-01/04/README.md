# Домашнее задание к занятию «Продвинутые методы работы с Terraform»

**Студент:** Ксения Волчица
**Дата выполнения:** 08.12.2026

## Чек-лист выполненных заданий

- [x] **Задание 1:** Создание ВМ через remote-модули (marketing и analytics) с метками, cloud-init, установкой nginx и проверкой через terraform console.
- [x] **Задание 2:** Создание локального модуля vpc (сеть + подсеть) с передачей переменных и outputs.
- [x] **Задание 3:** Работа со state (удаление модулей из state и импорт обратно с проверкой plan).
- [x] **Задание 4***: Доработка модуля vpc для создания подсетей во всех зонах (list(object)).
- [x] **Задание 5***: Создание модулей для MySQL (кластер + база данных + пользователь), преобразование в HA-кластер.
- [x] **Задание 6***: Создание S3-бакета (с обходом ошибки AccessDenied при версионировании).
- [x] **Задание 7***: Развёртывание Vault в Docker, создание секрета и чтение его через Terraform.
- [x] **Задание 8***: Разделение root-модуля на два (root_vpc и root_vm) с использованием remote state в S3.

**Все созданные ресурсы удалены** (кроме S3-бакета, который нужно оставить по условию задания).

## Задание 1: Создание ВМ через remote-модули

В рамках задания был использован готовый remote-модуль `git::https://github.com/udjin10/yandex_compute_instance.git?ref=main` для создания двух виртуальных машин, относящихся к разным проектам: `marketing` и `analytics`. Для обозначения принадлежности к проекту использованы метки (`labels`).

### 1. Настройка cloud-init

Файл `cloud-init.yml` был настроен для установки nginx и передачи SSH-ключа через переменную (без хардкода). SSH-ключ передается в `data.template_file` в блоке `vars`.

```yaml
#cloud-config
users:
  - name: ubuntu
    groups: sudo
    shell: /bin/bash
    sudo: ["ALL=(ALL) NOPASSWD:ALL"]
    ssh_authorized_keys:
      - ${ssh_key}

package_update: true
package_upgrade: false
packages:
  - nginx
  - vim
```

### 2. Код в main.tf

```hcl

# Создаем облачную сеть
resource "yandex_vpc_network" "develop" {
  name = "develop"
}

# Создаем подсеть
resource "yandex_vpc_subnet" "develop_a" {
  name           = "develop-ru-central1-a"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.develop.id
  v4_cidr_blocks = ["10.0.1.0/24"]
}

# Data source для рендеринга cloud-init с переменной SSH-ключа
data "template_file" "cloudinit" {
  template = file("${path.module}/cloud-init.yml")
  vars = {
    ssh_key = var.vms_ssh_root_key
  }
}

# Первая ВМ (marketing)
module "marketing_vm" {
  source         = "git::https://github.com/udjin10/yandex_compute_instance.git?ref=main"
  env_name       = "marketing"
  network_id     = yandex_vpc_network.develop.id
  subnet_zones   = ["ru-central1-a"]
  subnet_ids     = [yandex_vpc_subnet.develop_a.id]
  instance_name  = "marketing"
  instance_count = 1
  image_family   = "ubuntu-2004-lts"
  public_ip      = true

  labels = {
    owner   = "kseniya"
    project = "marketing"
  }

  metadata = {
    user-data          = data.template_file.cloudinit.rendered
    serial-port-enable = 1
  }
}

# Вторая ВМ (analytics)
module "analytics_vm" {
  source         = "git::https://github.com/udjin10/yandex_compute_instance.git?ref=main"
  env_name       = "analytics"
  network_id     = yandex_vpc_network.develop.id
  subnet_zones   = ["ru-central1-a"]
  subnet_ids     = [yandex_vpc_subnet.develop_a.id]
  instance_name  = "analytics"
  instance_count = 1
  image_family   = "ubuntu-2004-lts"
  public_ip      = true

  labels = {
    owner   = "kseniya"
    project = "analytics"
  }

  metadata = {
    user-data          = data.template_file.cloudinit.rendered
    serial-port-enable = 1
  }
}
```
### 3. Результат выполнения

После terraform apply были созданы две ВМ:

    - marketing-marketing-0 (метки: owner: kseniya, project: marketing)

    - analytics-analytics-0 (метки: owner: kseniya, project: analytics)

![ВМ с метками](img/01-two-vms-labels.png)
*Рис. 1: Список ВМ в ЛК Yandex Cloud (видны метки `owner: kseniya`, `project: marketing` и `project: analytics`).*

### 4. Проверка nginx

Подключение к ВМ marketing по SSH и проверка конфигурации nginx:

```bash

sudo nginx -t
```

**Результат:**

```text

nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```
![Проверка nginx](img/02-nginx-test.png)
*Рис. 2: Вывод `sudo nginx -t` в консоли ВМ marketing (конфигурация nginx успешно проверена).*

### 5. Содержимое модуля в terraform console

В terraform console было выведено содержимое модуля module.marketing_vm.

![Модуль marketing_vm](img/03-terraform-console-module.png)
*Рис. 3: Вывод `module.marketing_vm` в `terraform console` (содержимое модуля).*

## Задание 2: Локальный модуль vpc

В рамках задания был создан локальный модуль `vpc`, который создаёт одну сеть и одну подсеть в указанной зоне. Модуль принимает переменные `env_name`, `zone` и `cidr`, а возвращает ID подсети и сети через outputs.

### Код модуля

**`vpc/main.tf`**

```hcl
terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

resource "yandex_vpc_network" "this" {
  name = var.env_name
}

resource "yandex_vpc_subnet" "this" {
  name           = "${var.env_name}-${var.zone}"
  zone           = var.zone
  network_id     = yandex_vpc_network.this.id
  v4_cidr_blocks = [var.cidr]
}
```

**`vpc/variables.tf`**

```hcl

variable "env_name" {
  type        = string
  description = "Имя сети и подсети"
}

variable "zone" {
  type        = string
  description = "Зона доступности"
}

variable "cidr" {
  type        = string
  description = "CIDR блок для подсети"
}
```

**`vpc/outputs.tf`**

```hcl

output "subnet_id" {
  value = yandex_vpc_subnet.this.id
}

output "network_id" {
  value = yandex_vpc_network.this.id
}
```

### Проблема при инициализации и её решение

При первом запуске terraform init возникла ошибка:

```text

Error: Failed to query available provider packages
Could not retrieve the list of available versions for provider
hashicorp/yandex: provider registry.terraform.io/hashicorp/yandex
was not found in any of the search locations
```

**Причина:** в файле ~/.terraformrc была ошибочно добавлена строка exclude = ["registry.terraform.io/yandex-cloud/*"], которая исключала провайдер yandex-cloud/yandex из зеркала. Кроме того, в модуле vpc отсутствовал блок required_providers, из-за чего Terraform пытался найти провайдер hashicorp/yandex по умолчанию.

**Решение:**

    1. Убрали строку exclude из ~/.terraformrc.

    2. Добавили блок required_providers в vpc/main.tf с указанием yandex-cloud/yandex.

После этих исправлений terraform init и terraform apply прошли успешно.

### Результат

Модуль vpc_dev успешно создал сеть и подсеть, которые были использованы модулями ВМ. Все 4 ресурса (сеть, подсеть, две ВМ) созданы.

![Успешное применение Terraform](img/04-terraform-apply.png)
*Рис. 4: Вывод `terraform apply` с успешным созданием ресурсов через модули (сеть, подсеть, две ВМ).*

## Задание 3: Работа со state

В рамках задания были выполнены операции по удалению модулей из state и их последующему импорту.

### 1. Список ресурсов в state (до удаления)

Вывод команды `terraform state list`:

```text
data.template_file.cloudinit
module.analytics_vm.data.yandex_compute_image.my_image
module.analytics_vm.yandex_compute_instance.vm[0]
module.marketing_vm.data.yandex_compute_image.my_image
module.marketing_vm.yandex_compute_instance.vm[0]
module.vpc_dev.yandex_vpc_network.this
module.vpc_dev.yandex_vpc_subnet.this
```

![Список ресурсов в state](img/05-state-list.png)
*Рис. 5: Вывод `terraform state list` до удаления модулей.*

### 2. Удаление модулей из state

Выполнены команды:

```bash

terraform state rm module.vpc_dev
terraform state rm module.marketing_vm
terraform state rm module.analytics_vm
```

После удаления в state остался только data.template_file.cloudinit.

![Пустой state](img/06-state-empty.png)
*Рис. 6: Вывод `terraform state list` после удаления модулей (остался только data source).*

### 3. Импорт ресурсов обратно

Для импорта были выполнены команды (подставлены реальные ID из Yandex Cloud):

```bash

terraform import module.vpc_dev.yandex_vpc_network.this enpspq3nadddjbf1mnoq
terraform import module.vpc_dev.yandex_vpc_subnet.this e9b8l7r0ejlo173h5eim
terraform import module.marketing_vm.yandex_compute_instance.vm[0] fhmubmft1jn26vu2jvhg
terraform import module.analytics_vm.yandex_compute_instance.vm[0] fhmk3dq0gfbe16hgukv7
```

Примечание: При выполнении импорта возникли ошибки Resource already managed by Terraform из-за случайного дублирования команд (двойной импорт). Это не повлияло на итоговый результат — все ресурсы были успешно импортированы.
(Криво вставила из блокнота команды)

![Импорт ресурсов](img/07-state-import.png)
*Рис. 7: Процесс импорта ресурсов (видны ошибки дублирования, но итог — успешный импорт).*

### 4. Проверка terraform plan

После импорта выполнена команда terraform plan, которая показала отсутствие изменений:

```text

No changes. Your infrastructure matches the configuration.
```

![План без изменений](img/08-plan-no-changes.png)
*Рис. 8: Вывод `terraform plan` после импорта (изменений нет).*

## Задание 4* (Дополнительное): Модуль vpc с поддержкой нескольких подсетей

Модуль `vpc` был доработан: теперь он принимает переменную `subnets` типа `list(object)` и создаёт подсети во всех указанных зонах с помощью `for_each`.

### Код модуля

**`vpc/variables.tf`**

```hcl
variable "env_name" {
  type        = string
  description = "Имя сети"
}

variable "subnets" {
  type = list(object({
    zone = string
    cidr = string
  }))
  description = "Список подсетей (зона и CIDR)"
}
```

**`vpc/main.tf`**

```hcl

terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

resource "yandex_vpc_network" "this" {
  name = var.env_name
}

resource "yandex_vpc_subnet" "this" {
  for_each = { for idx, subnet in var.subnets : idx => subnet }

  name           = "${var.env_name}-${each.value.zone}"
  zone           = each.value.zone
  network_id     = yandex_vpc_network.this.id
  v4_cidr_blocks = [each.value.cidr]
}
```

**`vpc/outputs.tf`**

```hcl

output "network_id" {
  value = yandex_vpc_network.this.id
}

output "subnet_ids" {
  value = { for k, subnet in yandex_vpc_subnet.this : k => subnet.id }
}
```

### Вызов модуля в main.tf

```hcl

module "vpc_dev" {
  source   = "./vpc"
  env_name = "develop"
  subnets = [
    { zone = "ru-central1-a", cidr = "10.0.1.0/24" }
  ]
}
```

В модулях ВМ ссылка на подсеть теперь: module.vpc_dev.subnet_ids["0"].

### Результат

После terraform apply созданы сеть, подсеть и две ВМ.

![Обновление модуля vpc](img/09-vpc-module-update.png)
*Рис. 9: Вывод `terraform apply` после обновления модуля vpc (созданы сеть, подсеть и две ВМ).*

### Проверка в terraform console

![Модуль vpc_dev](img/10-console-vpc.png)
*Рис. 10: Вывод `module.vpc_dev` в `terraform console` (network_id и subnet_ids).*

## Задание 5* (Дополнительное): Модули для MySQL

Были созданы два модуля:
1.  **`mysql_cluster`** — создаёт managed-кластер MySQL с одним или двумя хостами (в зависимости от переменной `ha`).
2.  **`mysql_db`** — создаёт базу данных и пользователя в существующем кластере.

### Код модуля `mysql_cluster`

**`modules/mysql_cluster/main.tf`**

```hcl
terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

resource "yandex_mdb_mysql_cluster" "this" {
  name        = var.cluster_name
  environment = "PRESTABLE"
  network_id  = var.network_id
  version     = "8.0"

  resources {
    resource_preset_id = "b1.medium"
    disk_type_id       = "network-ssd"
    disk_size          = 10
  }

  dynamic "host" {
    for_each = var.ha ? [1, 2] : [1]
    content {
      zone      = "ru-central1-a"
      subnet_id = var.subnet_id
    }
  }
}
```

**`modules/mysql_cluster/variables.tf`**

```hcl

variable "cluster_name" {
  type        = string
  description = "Имя кластера MySQL"
}

variable "network_id" {
  type        = string
  description = "ID сети"
}

variable "subnet_id" {
  type        = string
  description = "ID подсети"
}

variable "ha" {
  type        = bool
  default     = false
  description = "Флаг высокой доступности (2 хоста, если true)"
}
```

**`modules/mysql_cluster/outputs.tf`**

```hcl

output "cluster_id" {
  value = yandex_mdb_mysql_cluster.this.id
}
```

### Код модуля mysql_db

**`modules/mysql_db/main.tf`**

```hcl

terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

resource "yandex_mdb_mysql_database" "this" {
  cluster_id = var.cluster_id
  name       = var.db_name
}

resource "yandex_mdb_mysql_user" "this" {
  cluster_id = var.cluster_id
  name       = var.user_name
  password   = var.user_password

  permission {
    database_name = yandex_mdb_mysql_database.this.name
    roles         = ["ALL"]
  }
}
```

**`modules/mysql_db/variables.tf`**

```hcl

variable "cluster_id" {
  type        = string
  description = "ID кластера MySQL"
}

variable "db_name" {
  type        = string
  description = "Имя базы данных"
}

variable "user_name" {
  type        = string
  description = "Имя пользователя"
}

variable "user_password" {
  type        = string
  description = "Пароль пользователя"
  sensitive   = true
}
```

### Вызов модулей в main.tf

```hcl

module "mysql_cluster" {
  source       = "./modules/mysql_cluster"
  cluster_name = "example"
  network_id   = module.vpc_dev.network_id
  subnet_id    = module.vpc_dev.subnet_ids["0"]
  ha           = false
}

module "mysql_db" {
  source        = "./modules/mysql_db"
  cluster_id    = module.mysql_cluster.cluster_id
  db_name       = "test"
  user_name     = "app"
  user_password = "password123"
}
```

### Проблема при создании пользователя и её решение

При первом создании пользователя возникла ошибка:

```text

rpc error: code = InvalidArgument desc = Validation error:
user_spec.permissions[0].roles: Number of elements must be greater than or equal to 1
```

**Причина:** в блоке permission не была указана роль (roles). Yandex Cloud требует хотя бы одну роль.

**Решение:** добавили roles = ["ALL"] в блок permission.

### Результат

    1. Создан кластер MySQL с одним хостом, база данных test и пользователь app.

![Создание кластера MySQL](img/11-mysql-cluster.png)
*Рис. 11: Создание кластера MySQL с одним хостом, базой данных и пользователем.*

    2. Затем изменена переменная ha = true, и кластер был преобразован в HA-кластер с двумя хостами.

![HA кластер](img/12-mysql-ha.png)
*Рис. 12: Преобразование кластера в HA-режим (добавлен второй хост).*

### Удаление ресурсов

После проверки все ресурсы были удалены командой terraform destroy.

![Удаление кластера](img/13-mysql-destroy.png)
*Рис. 13: Удаление всех ресурсов командой `terraform destroy`.*

## Задание 6* (Дополнительное): Создание S3-бакета

В рамках задания был создан S3-бакет с уникальным именем, который не нужно удалять (по условию задания). Изначально предполагалось использовать готовый модуль `terraform-yc-s3`, но при его использовании возникла ошибка `AccessDenied` при настройке версионирования (модуль использует AWS-провайдер, который требует реальных ключей доступа).

### Решение

Было принято решение создать бакет **напрямую** через ресурс `yandex_storage_bucket`, без использования remote-модуля и без настройки версионирования.

### Код в `s3.tf`

```hcl
resource "random_string" "unique_id" {
  length  = 8
  upper   = false
  lower   = true
  numeric = true
  special = false
}

resource "yandex_storage_bucket" "this" {
  bucket = "kseniya-bucket-final-${random_string.unique_id.result}"
}
```

### Результат

После terraform apply был создан S3-бакет kseniya-bucket-final-sl87wd0i.

![Создание S3-бакета](img/14-s3-bucket.png)
*Рис. 14: Вывод `terraform apply` с успешным созданием S3-бакета.*

![S3-бакет в ЛК](img/15-s3-bucket-lk.png)
*Рис. 15: Список бакетов в ЛК Yandex Cloud (виден созданный бакет).*

## Задание 7* (Дополнительное): Работа с HashiCorp Vault

В рамках задания был локально развернут Vault с помощью `docker-compose.yml` из демонстрации к лекции. Vault запущен в dev-режиме с токеном `education` на порту 8200.

### 1. Запуск Vault

```bash
cd ~/devops-netology/06-terraform-01/04/demonstration3
docker compose up -d
```

![Vault запущен](img/16-vault-running.png)
*Рис. 16: Контейнер Vault в статусе `Up` (порт 8200).*

### 2. Создание секрета в Vault

В веб-интерфейсе Vault (http://127.0.0.1:8200) создан секрет:

    - Path: secret/example

    - Key: test

    - Value: congrats!

![Vault UI](img/17-vault-ui.png)
*Рис. 17: Веб-интерфейс Vault (список Secrets Engines).*

![Секрет в Vault](img/18-vault-secret.png)
*Рис. 18: Созданный секрет `test: congrats!` в Vault.*

### 3. Чтение секрета через Terraform

Создан файл vault.tf:

```hcl

provider "vault" {
  address         = "http://127.0.0.1:8200"
  skip_tls_verify = true
  token           = "education"
}

data "vault_generic_secret" "vault_example" {
  path = "secret/example"
}

output "vault_example" {
  value = nonsensitive(data.vault_generic_secret.vault_example.data)
}
```

После terraform apply секрет был успешно прочитан и выведен в output:

```text

vault_example = tomap({
  "test" = "congrats!"
})
```

![Чтение секрета Terraform](img/19-terraform-vault.png)
*Рис. 19: Вывод `terraform apply` с прочитанным секретом из Vault.*

## Задание 8* (Дополнительное): Разделение root-модуля на два с помощью remote state

Были созданы два отдельных root-модуля:
1.  **`root_vpc`** — создаёт сеть и подсеть. State хранится в S3-бакете (`vpc/terraform.tfstate`).
2.  **`root_vm`** — создаёт ВМ, используя данные из remote state `root_vpc` (через `data.terraform_remote_state`). State хранится в S3-бакете (`vm/terraform.tfstate`).

### Настройка S3-backend

Для хранения state использован S3-бакет `kseniya-bucket-final-sl87wd0i`, созданный в Задании 6*. В блоке `backend "s3"` добавлены параметры:

```hcl
backend "s3" {
  endpoint                    = "https://storage.yandexcloud.net"
  bucket                      = "kseniya-bucket-final-sl87wd0i"
  region                      = "ru-central1"
  key                         = "vpc/terraform.tfstate"
  access_key                  = "YOUR_ACCESS_KEY"
  secret_key                  = "YOUR_SECRET_KEY"
  skip_region_validation      = true
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}
```

### Код в root_vpc/main.tf

```hcl

module "vpc" {
  source   = "../vpc"
  env_name = "develop-remote"
  subnets = [
    { zone = "ru-central1-a", cidr = "10.0.1.0/24" }
  ]
}

output "network_id" {
  value = module.vpc.network_id
}

output "subnet_ids" {
  value = module.vpc.subnet_ids
}
```

### Код в root_vm/main.tf

```hcl

data "terraform_remote_state" "vpc" {
  backend = "s3"
  config = {
    # ... те же параметры, что и для backend, но key = "vpc/terraform.tfstate"
  }
}

module "vm" {
  source       = "../modules/yandex_compute_instance"
  env_name     = "marketing"
  network_id   = data.terraform_remote_state.vpc.outputs.network_id
  subnet_zones = ["ru-central1-a"]
  subnet_ids   = [data.terraform_remote_state.vpc.outputs.subnet_ids["0"]]
  instance_name  = "marketing"
  instance_count = 1
  image_family   = "ubuntu-2004-lts"
  public_ip      = true

  labels = {
    owner   = "kseniya"
    project = "marketing"
  }

  metadata = {
    user-data          = file("${path.module}/cloud-init.yml")
    serial-port-enable = 1
  }
}
```

### Результат

    1. В root_vpc созданы сеть develop-remote и подсеть. State сохранён в S3.

    2. В root_vm создана ВМ marketing-marketing-0, которая использует ID сети и подсети из remote state.

![Remote state VPC](img/20-remote-state-vpc.png)
*Рис. 20: Вывод `terraform apply` в `root_vpc` (создана сеть и подсеть, state в S3).*

![Remote state VM](img/21-remote-state-vm.png)
*Рис. 21: Вывод `terraform apply` в `root_vm` (создана ВМ, используются данные из remote state).*

## Ссылки на репозитории с выполненными заданиями

GitHub: https://github.com/kseniya-volchitsa/devops-netology

GitLab: https://gitlab.com/vol4ica13131313/devops-netology
