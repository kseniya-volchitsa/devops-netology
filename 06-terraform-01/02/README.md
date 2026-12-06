# Домашнее задание к занятию «Основы Terraform. Yandex Cloud»

Студент: Ксения Волчица
Дата выполнения: 06.12.2026

## Задание 1

### 1. Создание сервисного аккаунта и ключа

Для работы Terraform с Yandex Cloud был создан сервисный аккаунт `terraform-sa` и авторизованный ключ, сохраненный в файл `~/.authorized_key.json`. Сервисному аккаунту назначена роль `editor` на каталог `default`.

**Скриншот:** `01-service-account.png` (подтверждает создание файла ключа).

![Сервисный аккаунт](img/01-service-account.png)

### 2. Исправление синтаксических ошибок

В исходном коде были найдены и исправлены следующие намеренные ошибки:

1. **Опечатка в названии платформы:** `standart-v4` → `standard-v3` (в Yandex Cloud нет платформы `standard-v4` без буквы `a`, а `standard-v3` является актуальной).
2. **Неверные ресурсы:** `cores = 1` и `memory = 1` заменены на `cores = 2`, `memory = 2` (минимальные требования для выбранной платформы).
3. **Недопустимое значение `core_fraction`:** значение `5` не поддерживается платформой `standard-v3` (допустимы 20, 50, 100), поэтому установлено `20`.
4. **Версия Terraform:** `required_version = "~>1.12.0"` заменено на `>=1.12.0`, так как установленная версия Terraform — 1.17.3.
5. **Функция `file()`:** в `service_account_key_file` убрана функция `file()`, так как провайдер ожидает путь к файлу, а не его содержимое.

**Скриншот:** `02-fixed-code.png` (подтверждает исправленный код).

![Исправленный код](img/02-fixed-code.png)

### 3. Применение конфигурации

После исправления ошибок был выполнен `terraform apply`, который успешно создал сеть, подсеть и виртуальную машину.

**Скриншот:** `03-terraform-apply.png` (подтверждает успешное создание ресурсов).

![Применение Terraform](img/03-terraform-apply.png)

### 4. Подключение к ВМ и проверка IP

Внешний IP-адрес ВМ: **46.21.245.193**. Подключение к ВМ было выполнено через Cloud Shell (из-за проблем с SSH-доступом с локальной машины, вызванных инфраструктурными сбоями в Yandex Cloud). Внутри ВМ выполнена команда `curl ifconfig.me`, которая подтвердила тот же IP-адрес.

**Скриншот:** `04-vm-created.png` (внешний IP-адрес ВМ).
![ВМ создана](img/04-vm-created.png)

**Скриншот:** `05-curl-ip.png` (вывод `curl ifconfig.me`).
![Проверка IP](img/05-curl-ip.png)

### 5. Ответы на вопросы

**В чём суть синтаксических ошибок?**
Ошибки были связаны с опечатками в названии платформы (`standart` вместо `standard`), неверными значениями ресурсов (`cores = 1` вместо минимально допустимых `2`), недопустимым значением `core_fraction` (5 вместо 20 для платформы `standard-v3`), а также с неверным использованием функции `file()` для передачи пути к файлу ключа. Кроме того, версия Terraform в ограничении `~>1.12.0` не соответствовала установленной версии 1.17.3.

**Как могут пригодиться параметры `preemptible = true` и `core_fraction = 5`?**
Параметр `preemptible = true` создаёт **прерываемую** виртуальную машину. Такие ВМ стоят значительно дешевле (примерно в 3-4 раза), но могут быть остановлены облаком в любой момент. Это отлично подходит для учебных задач, тестовых окружений и CI/CD, где не требуется постоянная работа 24/7.
Параметр `core_fraction` задаёт гарантированную долю производительности vCPU. Значение `5` (или `20` для `standard-v3`) означает, что ВМ гарантированно получает только эту долю процессорного времени. Это экономит деньги, но подходит только для лёгких задач. В текущей конфигурации платформа `standard-v3` не поддерживает значение `5` (минимум 20), поэтому в коде пришлось использовать `20`.

---

## Задание 2: Замена хардкода на переменные

В файле `main.tf` были заменены все хардкод-значения для ресурсов `yandex_compute_image` и `yandex_compute_instance` на переменные. К названиям переменных для первой ВМ добавлен префикс `vm_web_`.

### Изменения в коде

Было (хардкод):
```hcl
data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2004-lts"
}

resource "yandex_compute_instance" "platform" {
  name        = "netology-develop-platform-web"
  platform_id = "standard-v3"
  
  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }
```

Все новые переменные объявлены в variables.tf с указанием типа и default (значения перенесены из main.tf).

**Проверка изменений**

После замены хардкода на переменные был выполнен terraform plan. Terraform показал, что изменений в инфраструктуре нет (после предварительной синхронизации метаданных через terraform apply):

```text

No changes. Your infrastructure matches the configuration.
```

![План без изменений](img/06-plan-no-changes.png)


## Задание 3: Создание второй ВМ и файла `vms_platform.tf`

В корне проекта был создан файл `vms_platform.tf`, в который перенесены все переменные для первой ВМ (с префиксом `vm_web_`). В этот же файл добавлены переменные для второй ВМ (с префиксом `vm_db_`).

В файле `main.tf` был скопирован блок ресурса и создана вторая ВМ:

```hcl
resource "yandex_compute_instance" "platform_db" {
  name        = var.vm_db_name        # "netology-develop-platform-db"
  platform_id = var.vm_db_platform_id # "standard-v3"
  zone        = var.vm_db_zone        # "ru-central1-a" (вынужденная замена, см. примечание)
  
  resources {
    cores         = var.vm_db_cores         # 2
    memory        = var.vm_db_memory        # 2
    core_fraction = var.vm_db_core_fraction # 20
  }
  
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.image_id
    }
  }
  
  scheduling_policy {
    preemptible = var.vm_db_preemptible # true
  }
  
  network_interface {
    subnet_id = yandex_vpc_subnet.develop_db.id
    nat       = true
  }

  metadata = {
    serial-port-enable = 1
    ssh-keys           = "ubuntu:${var.vms_ssh_root_key}"
  }
}
```

**Примечание по зоне доступности**

В задании указано, что ВМ netology-develop-platform-db должна работать в зоне ru-central1-b. Однако на момент выполнения задания эта зона была недоступна из-за последствий атаки на дата-центр в Сасово в октябре 2026 года (официальная документация Yandex Cloud подтверждает, что зона ru-central1-b является недоступной). В связи с этим ВМ была вынужденно создана в зоне ru-central1-a (там же, где и первая ВМ), а для неё была создана отдельная подсеть develop-db с CIDR 10.0.3.0/24, чтобы избежать конфликта с существующей подсетью.

**Применение изменений**

После добавления второй ВМ был выполнен terraform apply, который создал новую подсеть и ВМ netology-develop-platform-db.

![Создание второй ВМ](img/07-two-vms.png)

## Задание 4: Настройка output-переменных

В файле `outputs.tf` был объявлен один output, который содержит информацию о каждой из ВМ: `instance_name`, `external_ip` и `fqdn`. Данные берутся напрямую из созданных ресурсов (без хардкода).

### Код в `outputs.tf`

```hcl
output "vms_info" {
  value = [
    {
      instance_name = yandex_compute_instance.platform.name
      external_ip   = yandex_compute_instance.platform.network_interface[0].nat_ip_address
      fqdn          = yandex_compute_instance.platform.fqdn
    },
    {
      instance_name = yandex_compute_instance.platform_db.name
      external_ip   = yandex_compute_instance.platform_db.network_interface[0].nat_ip_address
      fqdn          = yandex_compute_instance.platform_db.fqdn
    }
  ]
  description = "Информация о созданных ВМ"
}
```

**Применение и вывод**

После выполнения terraform apply и команды terraform output был получен следующий результат:


```text

vms_info = [
  {
    "external_ip" = "46.21.245.193"
    "fqdn" = "fhmfmufd62hcp4e6cird.auto.internal"
    "instance_name" = "netology-develop-platform-web"
  },
  {
    "external_ip" = "84.201.145.120"
    "fqdn" = "fhmlarrfr37kdi3egrl5.auto.internal"
    "instance_name" = "netology-develop-platform-db"
  },
]
```
![Вывод terraform output](img/08-terraform-output.png)

## Задание 5: Использование `locals` для имен ВМ

В файле `locals.tf` был создан блок `locals`, который формирует имена ВМ с использованием интерполяции `${..}` из нескольких переменных (`vpc_name` и суффиксов):

```hcl
locals {
  vm_web_name = "${var.vpc_name}-${var.vm_web_name_suffix}"
  vm_db_name  = "${var.vpc_name}-${var.vm_db_name_suffix}"
}
```

В vms_platform.tf были добавлены переменные суффиксов:
```hcl

variable "vm_web_name_suffix" {
  type        = string
  default     = "platform-web"
  description = "Суффикс имени для WEB ВМ"
}

variable "vm_db_name_suffix" {
  type        = string
  default     = "platform-db"
  description = "Суффикс имени для DB ВМ"
}
```

В main.tf имена ВМ были заменены на локальные переменные:

    name = local.vm_web_name (вместо var.vm_web_name)

    name = local.vm_db_name (вместо var.vm_db_name)

После применения изменений имена ВМ обновились:

    WEB: develop-platform-web

    DB: develop-platform-db

![План после locals](img/09-plan-locals.png)


#### Задание 6

## Задание 6: Объединение переменных в map-объекты

Вместо отдельных переменных для `cores`, `memory` и `core_fraction` была создана единая map-переменная `vms_resources` с вложенными объектами для каждой ВМ. Также была создана общая map-переменная `metadata` для всех ВМ.

### Код в `vms_platform.tf`

```hcl
variable "vms_resources" {
  type = map(object({
    cores         = number
    memory        = number
    core_fraction = number
  }))
  default = {
    web = {
      cores         = 2
      memory        = 2
      core_fraction = 20
    }
    db = {
      cores         = 2
      memory        = 2
      core_fraction = 20
    }
  }
  description = "Ресурсы для ВМ"
}

variable "metadata" {
  type = map(string)
  default = {
    serial-port-enable = "1"
  }
  description = "Общие метаданные для ВМ"
}
```

**Код в locals.tf**

```hcl

locals {
  vm_web_name = "${var.vpc_name}-${var.vm_web_name_suffix}"
  vm_db_name  = "${var.vpc_name}-${var.vm_db_name_suffix}"
  
  # Общие metadata для всех ВМ (ssh-keys берется из переменной)
  metadata = merge(var.metadata, {
    "ssh-keys" = "ubuntu:${var.vms_ssh_root_key}"
  })
}
```
**Код в main.tf**

```hcl

resource "yandex_compute_instance" "platform" {
  ...
  resources {
    cores         = var.vms_resources["web"].cores
    memory        = var.vms_resources["web"].memory
    core_fraction = var.vms_resources["web"].core_fraction
  }
  ...
  metadata = local.metadata
}

resource "yandex_compute_instance" "platform_db" {
  ...
  resources {
    cores         = var.vms_resources["db"].cores
    memory        = var.vms_resources["db"].memory
    core_fraction = var.vms_resources["db"].core_fraction
  }
  ...
  metadata = local.metadata
}
```

Неиспользуемые переменные в variables.tf (cores, memory, core_fraction для каждой ВМ) были закомментированы.

После выполнения terraform plan Terraform подтвердил, что изменений нет:

```text

No changes. Your infrastructure matches the configuration.
```

![План после map-переменных](img/10-plan-maps.png)

## Задание 7* (Дополнительное): Работа с terraform console

В файле `console.tf` объявлены локальные переменные `test_list`, `test_map` и `servers`. С помощью `terraform console` были выполнены следующие команды:

### 1. Второй элемент списка `test_list`
```hcl
> local.test_list[1]
"staging"
```

### 2. Длина списка test_list

```hcl

> length(local.test_list)
3
```

### 3. Значение ключа admin из test_map

```hcl

> local.test_map.admin
"John"
```

### 4. Интерполяционное выражение

Результат: строка, описывающая production-сервер.

```hcl

> "${local.test_map.admin} is admin for production server based on OS ${local.servers.production.image} with ${local.servers.production.cpu} vcpu, ${local.servers.production.ram} ram and ${length(local.servers.production.disks)} virtual disks"
"John is admin for production server based on OS ubuntu-20-04 with 10 vcpu, 40 ram and 4 virtual disks"
```

![terraform console](img/11-console-task7.png)

## Задание 8* (Дополнительное): Переменная `test` и её тип

В файле `vms_platform.tf` была объявлена переменная `test` со следующим значением и типом:

```hcl
variable "test" {
  type = list(map(list(string)))
  default = [
    {
      "dev1" = [
        "ssh -o 'StrictHostKeyChecking=no' ubuntu@62.84.124.117",
        "10.0.1.7",
      ]
    },
    ...
  ]
}
```

Тип list(map(list(string))) означает: список, содержащий объекты-словари (map), значения которых — списки строк.

В terraform console были выполнены следующие команды:

```hcl

> type(var.test)
list(map(list(string)))

> var.test[0]["dev1"][0]
"ssh -o 'StrictHostKeyChecking=no' ubuntu@62.84.124.117"
```

![terraform console task 8](img/12-console-task8.png)

## Задание 9* (Дополнительное): Настройка NAT-шлюза

Был создан NAT-шлюз (`yandex_vpc_gateway`) и таблица маршрутизации (`yandex_vpc_route_table`), которая направляет весь исходящий трафик (`0.0.0.0/0`) через этот шлюз. Таблица привязана к обеим подсетям, а у ВМ убран публичный IP (`nat = false`).

### Код в `main.tf`

```hcl
resource "yandex_vpc_gateway" "nat_gateway" {
  name = "nat-gateway"
  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "nat_route" {
  name       = "nat-route-table"
  network_id = yandex_vpc_network.develop.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat_gateway.id
  }
}
```

В подсети добавлен route_table_id = yandex_vpc_route_table.nat_route.id, а в network_interface ВМ установлено nat = false.

### Проверка

После применения изменений доступ к ВМ осуществлялся через серийную консоль (предварительно был задан пароль для пользователя ubuntu). Команда curl ifconfig.me показала IP-адрес 178.154.236.114, который отличается от прежнего публичного IP ВМ (84.201.172.147), что подтверждает наличие выхода в интернет через NAT-шлюз.

![NAT gateway](img/13-nat-gateway.png)

### Удаление ресурсов

В соответствии с требованиями задания все созданные ресурсы были удалены командой terraform destroy.

```
terraform destroy -auto-approve
data.yandex_compute_image.ubuntu: Reading...
yandex_vpc_network.develop: Refreshing state... [id=enpvogiuv161cb3t6m5p]
yandex_vpc_gateway.nat_gateway: Refreshing state... [id=enpkq1tgts64norlbpvk]
data.yandex_compute_image.ubuntu: Read complete after 0s [id=fd8sv3jk4lrj9b35doen]
yandex_vpc_route_table.nat_route: Refreshing state... [id=enpp698b2422320bekdm]
yandex_vpc_subnet.develop_db: Refreshing state... [id=e9bv9kl3dhdea1abc8kn]
yandex_vpc_subnet.develop: Refreshing state... [id=e9blivt8jfkql81m7chm]
yandex_compute_instance.platform_db: Refreshing state... [id=fhmlarrfr37kdi3egrl5]
yandex_compute_instance.platform: Refreshing state... [id=fhmfmufd62hcp4e6cird]

Terraform used the selected providers to generate the following execution plan. Resource
actions are indicated with the following symbols:
  - destroy

Terraform will perform the following actions:

  # yandex_compute_instance.platform will be destroyed
  - resource "yandex_compute_instance" "platform" {
      - created_at                = "2026-12-06T17:21:52Z" -> null
      - folder_id                 = "b1gj0t5ngn83u02ifv9a" -> null
      - fqdn                      = "fhmfmufd62hcp4e6cird.auto.internal" -> null
      - hardware_generation       = [
          - {
              - generation2_features = []
              - legacy_features      = [
                  - {
                      - pci_topology = "PCI_TOPOLOGY_V2"
                    },
                ]
            },
        ] -> null
      - id                        = "fhmfmufd62hcp4e6cird" -> null
      - labels                    = {} -> null
      - metadata                  = {
          - "serial-port-enable" = "1"
          - "ssh-keys"           = "ubuntu:ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFS2q2xENNE8XE5/b3q5DYDDKr5nfmLGzakriVoAzvoh kseniya-volchitsa@users.noreply.github.com"
        } -> null
      - name                      = "develop-platform-web" -> null
      - network_acceleration_type = "standard" -> null
      - platform_id               = "standard-v3" -> null
      - status                    = "running" -> null
      - zone                      = "ru-central1-a" -> null
        # (6 unchanged attributes hidden)

      - boot_disk {
          - auto_delete = true -> null
          - device_name = "fhmsu4cb4hd6sk386pak" -> null
          - disk_id     = "fhmsu4cb4hd6sk386pak" -> null
          - mode        = "READ_WRITE" -> null

          - initialize_params {
              - block_size  = 4096 -> null
              - image_id    = "fd8sv3jk4lrj9b35doen" -> null
                name        = null
              - size        = 5 -> null
              - type        = "network-hdd" -> null
                # (3 unchanged attributes hidden)
            }
        }

      - metadata_options {
          - aws_v1_http_endpoint = 1 -> null
          - aws_v1_http_token    = 2 -> null
          - aws_v2_http_endpoint = 1 -> null
          - aws_v2_http_token    = 1 -> null
          - gce_http_endpoint    = 1 -> null
          - gce_http_token       = 1 -> null
        }

      - network_interface {
          - index              = 0 -> null
          - ip_address         = "10.0.1.21" -> null
          - ipv4               = true -> null
          - ipv6               = false -> null
          - mac_address        = "d0:0d:fb:79:ed:30" -> null
          - nat                = false -> null
          - security_group_ids = [] -> null
          - subnet_id          = "e9blivt8jfkql81m7chm" -> null
            # (3 unchanged attributes hidden)
        }

      - placement_policy {
          - host_affinity_rules       = [] -> null
          - placement_group_partition = 0 -> null
            # (1 unchanged attribute hidden)
        }

      - resources {
          - core_fraction = 20 -> null
          - cores         = 2 -> null
          - gpus          = 0 -> null
          - memory        = 2 -> null
        }

      - scheduling_policy {
          - preemptible = true -> null
        }
    }

  # yandex_compute_instance.platform_db will be destroyed
  - resource "yandex_compute_instance" "platform_db" {
      - created_at                = "2026-12-06T19:10:52Z" -> null
      - folder_id                 = "b1gj0t5ngn83u02ifv9a" -> null
      - fqdn                      = "fhmlarrfr37kdi3egrl5.auto.internal" -> null
      - hardware_generation       = [
          - {
              - generation2_features = []
              - legacy_features      = [
                  - {
                      - pci_topology = "PCI_TOPOLOGY_V2"
                    },
                ]
            },
        ] -> null
      - id                        = "fhmlarrfr37kdi3egrl5" -> null
      - labels                    = {} -> null
      - metadata                  = {
          - "serial-port-enable" = "1"
          - "ssh-keys"           = "ubuntu:ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFS2q2xENNE8XE5/b3q5DYDDKr5nfmLGzakriVoAzvoh kseniya-volchitsa@users.noreply.github.com"
        } -> null
      - name                      = "develop-platform-db" -> null
      - network_acceleration_type = "standard" -> null
      - platform_id               = "standard-v3" -> null
      - status                    = "running" -> null
      - zone                      = "ru-central1-a" -> null
        # (6 unchanged attributes hidden)

      - boot_disk {
          - auto_delete = true -> null
          - device_name = "fhmhb708otc15bkdlpfq" -> null
          - disk_id     = "fhmhb708otc15bkdlpfq" -> null
          - mode        = "READ_WRITE" -> null

          - initialize_params {
              - block_size  = 4096 -> null
              - image_id    = "fd8sv3jk4lrj9b35doen" -> null
                name        = null
              - size        = 5 -> null
              - type        = "network-hdd" -> null
                # (3 unchanged attributes hidden)
            }
        }

      - metadata_options {
          - aws_v1_http_endpoint = 1 -> null
          - aws_v1_http_token    = 2 -> null
          - aws_v2_http_endpoint = 1 -> null
          - aws_v2_http_token    = 1 -> null
          - gce_http_endpoint    = 1 -> null
          - gce_http_token       = 1 -> null
        }

      - network_interface {
          - index              = 0 -> null
          - ip_address         = "10.0.3.10" -> null
          - ipv4               = true -> null
          - ipv6               = false -> null
          - mac_address        = "d0:0d:15:56:f6:fd" -> null
          - nat                = false -> null
          - security_group_ids = [] -> null
          - subnet_id          = "e9bv9kl3dhdea1abc8kn" -> null
            # (3 unchanged attributes hidden)
        }

      - placement_policy {
          - host_affinity_rules       = [] -> null
          - placement_group_partition = 0 -> null
            # (1 unchanged attribute hidden)
        }

      - resources {
          - core_fraction = 20 -> null
          - cores         = 2 -> null
          - gpus          = 0 -> null
          - memory        = 2 -> null
        }

      - scheduling_policy {
          - preemptible = true -> null
        }
    }

  # yandex_vpc_gateway.nat_gateway will be destroyed
  - resource "yandex_vpc_gateway" "nat_gateway" {
      - created_at  = "2026-12-06T22:57:30Z" -> null
      - folder_id   = "b1gj0t5ngn83u02ifv9a" -> null
      - id          = "enpkq1tgts64norlbpvk" -> null
      - labels      = {} -> null
      - name        = "nat-gateway" -> null
        # (1 unchanged attribute hidden)

      - shared_egress_gateway {}
    }

  # yandex_vpc_network.develop will be destroyed
  - resource "yandex_vpc_network" "develop" {
      - created_at                = "2026-12-06T17:19:18Z" -> null
      - default_security_group_id = "enpm61bmdh3ubua353pr" -> null
      - folder_id                 = "b1gj0t5ngn83u02ifv9a" -> null
      - id                        = "enpvogiuv161cb3t6m5p" -> null
      - labels                    = {} -> null
      - name                      = "develop" -> null
      - subnet_ids                = [
          - "e9blivt8jfkql81m7chm",
          - "e9bv9kl3dhdea1abc8kn",
        ] -> null
        # (1 unchanged attribute hidden)
    }

  # yandex_vpc_route_table.nat_route will be destroyed
  - resource "yandex_vpc_route_table" "nat_route" {
      - created_at  = "2026-12-06T22:57:30Z" -> null
      - folder_id   = "b1gj0t5ngn83u02ifv9a" -> null
      - id          = "enpp698b2422320bekdm" -> null
      - labels      = {} -> null
      - name        = "nat-route-table" -> null
      - network_id  = "enpvogiuv161cb3t6m5p" -> null
        # (1 unchanged attribute hidden)

      - static_route {
          - destination_prefix = "0.0.0.0/0" -> null
          - gateway_id         = "enpkq1tgts64norlbpvk" -> null
            # (1 unchanged attribute hidden)
        }
    }

  # yandex_vpc_subnet.develop will be destroyed
  - resource "yandex_vpc_subnet" "develop" {
      - created_at     = "2026-12-06T17:19:21Z" -> null
      - folder_id      = "b1gj0t5ngn83u02ifv9a" -> null
      - id             = "e9blivt8jfkql81m7chm" -> null
      - labels         = {} -> null
      - name           = "develop" -> null
      - network_id     = "enpvogiuv161cb3t6m5p" -> null
      - route_table_id = "enpp698b2422320bekdm" -> null
      - v4_cidr_blocks = [
          - "10.0.1.0/24",
        ] -> null
      - v6_cidr_blocks = [] -> null
      - zone           = "ru-central1-a" -> null
        # (1 unchanged attribute hidden)
    }

  # yandex_vpc_subnet.develop_db will be destroyed
  - resource "yandex_vpc_subnet" "develop_db" {
      - created_at     = "2026-12-06T19:10:51Z" -> null
      - folder_id      = "b1gj0t5ngn83u02ifv9a" -> null
      - id             = "e9bv9kl3dhdea1abc8kn" -> null
      - labels         = {} -> null
      - name           = "develop-db" -> null
      - network_id     = "enpvogiuv161cb3t6m5p" -> null
      - route_table_id = "enpp698b2422320bekdm" -> null
      - v4_cidr_blocks = [
          - "10.0.3.0/24",
        ] -> null
      - v6_cidr_blocks = [] -> null
      - zone           = "ru-central1-a" -> null
        # (1 unchanged attribute hidden)
    }

Plan: 0 to add, 0 to change, 7 to destroy.

Changes to Outputs:
  - vms_info = [
      - {
          - external_ip   = ""
          - fqdn          = "fhmfmufd62hcp4e6cird.auto.internal"
          - instance_name = "develop-platform-web"
        },
      - {
          - external_ip   = ""
          - fqdn          = "fhmlarrfr37kdi3egrl5.auto.internal"
          - instance_name = "develop-platform-db"
        },
    ] -> null
yandex_compute_instance.platform_db: Destroying... [id=fhmlarrfr37kdi3egrl5]
yandex_compute_instance.platform: Destroying... [id=fhmfmufd62hcp4e6cird]
yandex_compute_instance.platform: Still destroying... [id=fhmfmufd62hcp4e6cird, 00m10s elapsed]
yandex_compute_instance.platform_db: Still destroying... [id=fhmlarrfr37kdi3egrl5, 00m10s elapsed]
yandex_compute_instance.platform: Still destroying... [id=fhmfmufd62hcp4e6cird, 00m20s elapsed]
yandex_compute_instance.platform_db: Still destroying... [id=fhmlarrfr37kdi3egrl5, 00m20s elapsed]
yandex_compute_instance.platform: Destruction complete after 24s
yandex_vpc_subnet.develop: Destroying... [id=e9blivt8jfkql81m7chm]
yandex_vpc_subnet.develop: Destruction complete after 2s
yandex_compute_instance.platform_db: Still destroying... [id=fhmlarrfr37kdi3egrl5, 00m30s elapsed]
yandex_compute_instance.platform_db: Destruction complete after 32s
yandex_vpc_subnet.develop_db: Destroying... [id=e9bv9kl3dhdea1abc8kn]
yandex_vpc_subnet.develop_db: Destruction complete after 4s
yandex_vpc_route_table.nat_route: Destroying... [id=enpp698b2422320bekdm]
yandex_vpc_route_table.nat_route: Destruction complete after 1s
yandex_vpc_gateway.nat_gateway: Destroying... [id=enpkq1tgts64norlbpvk]
yandex_vpc_network.develop: Destroying... [id=enpvogiuv161cb3t6m5p]
yandex_vpc_network.develop: Destruction complete after 0s
yandex_vpc_gateway.nat_gateway: Destruction complete after 0s

Destroy complete! Resources: 7 destroyed.
```
![terraform destroy](img/14-terraform-destroy.png)

## Ссылки на репозитории с выполненными заданиями

GitHub: https://github.com/kseniya-volchitsa/devops-netology
GitLab: https://gitlab.com/vol4ica13131313/devops-netology

