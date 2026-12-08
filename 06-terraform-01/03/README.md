# Домашнее задание к занятию «Управляющие конструкции в коде Terraform»

Студент: Ксения Волчица
Дата выполнения: 08.12.2026

## Задание 1: Группа безопасности

В рамках задания был изучен проект и выполнена его инициализация. Исходный код создаёт VPC-сеть, подсеть и группу безопасности с динамическими правилами (ingress и egress).

### Код группы безопасности (из `security.tf`)

```hcl
resource "yandex_vpc_security_group" "example" {
  name       = "example_dynamic"
  network_id = yandex_vpc_network.develop.id
  folder_id  = var.folder_id

  dynamic "ingress" {
    for_each = var.security_group_ingress
    content {
      protocol       = lookup(ingress.value, "protocol", null)
      description    = lookup(ingress.value, "description", null)
      port           = lookup(ingress.value, "port", null)
      from_port      = lookup(ingress.value, "from_port", null)
      to_port        = lookup(ingress.value, "to_port", null)
      v4_cidr_blocks = lookup(ingress.value, "v4_cidr_blocks", null)
    }
  }

  dynamic "egress" {
    for_each = var.security_group_egress
    content {
      protocol       = lookup(egress.value, "protocol", null)
      description    = lookup(egress.value, "description", null)
      port           = lookup(egress.value, "port", null)
      from_port      = lookup(egress.value, "from_port", null)
      to_port        = lookup(egress.value, "to_port", null)
      v4_cidr_blocks = lookup(egress.value, "v4_cidr_blocks", null)
    }
  }
}
```

### Результат

После выполнения terraform apply была создана группа безопасности example_dynamic с тремя входящими правилами (SSH, HTTP, HTTPS) и одним исходящим правилом (весь трафик).

![Группа безопасности](img/01-security-group.png)
*Рис. 1: Входящие правила группы безопасности `example_dynamic` в ЛК Yandex Cloud (SSH, HTTP, HTTPS).*

## Задание 2: Создание ВМ с помощью count и for_each

В рамках задания были созданы 4 виртуальные машины:

    web-1 и web-2 — с помощью мета-аргумента count (файл count-vm.tf).

    main и replica — с помощью мета-аргумента for_each (файл for_each-vm.tf).

Для ВМ web использована созданная в Задании 1 группа безопасности. Публичный SSH-ключ считывается через функцию file("~/.ssh/id_ed25519.pub") и передаётся в блок metadata.

### Код в count-vm.tf

```hcl

resource "yandex_compute_instance" "web" {
  count = 2
  name  = "web-${count.index + 1}"
  
  platform_id = "standard-v3"
  zone        = var.default_zone
  
  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }
  
  boot_disk {
    initialize_params {
      image_id = "fd8sv3jk4lrj9b35doen"
      type     = "network-ssd"
    }
  }
  
  scheduling_policy {
    preemptible = true
  }
  
  network_interface {
    subnet_id          = yandex_vpc_subnet.develop.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.example.id]
  }
  
  metadata = {
    serial-port-enable = 1
    ssh-keys           = "ubuntu:${file("~/.ssh/id_ed25519.pub")}"
  }
  
  depends_on = [yandex_compute_instance.db]
}
```

### Код в for_each-vm.tf

```hcl

variable "each_vm" {
  type = list(object({
    vm_name     = string
    cpu         = number
    ram         = number
    disk_volume = number
  }))
  default = [
    {
      vm_name     = "main"
      cpu         = 2
      ram         = 2
      disk_volume = 10
    },
    {
      vm_name     = "replica"
      cpu         = 2
      ram         = 4
      disk_volume = 5
    }
  ]
}

resource "yandex_compute_instance" "db" {
  for_each = { for idx, vm in var.each_vm : vm.vm_name => vm }
  
  name        = each.value.vm_name
  platform_id = "standard-v3"
  zone        = var.default_zone
  
  resources {
    cores         = each.value.cpu
    memory        = each.value.ram
    core_fraction = 20
  }
  
  boot_disk {
    initialize_params {
      image_id = "fd8sv3jk4lrj9b35doen"
      size     = each.value.disk_volume
    }
  }
  
  scheduling_policy {
    preemptible = true
  }
  
  network_interface {
    subnet_id          = yandex_vpc_subnet.develop.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.example.id]
  }
 
   metadata = {
   serial-port-enable = 1
   ssh-keys           = "ubuntu:${file("~/.ssh/id_ed25519.pub")}"
  }
}

```

### Проблемы с квотами и их решение

При создании ВМ возникла ошибка: ResourceExhausted: The limit on total size of network-hdd disks has exceeded for zone "ru-central1-a". Это означало, что квота на диски типа network-hdd в зоне ru-central1-a была исчерпана.

#### Как решали:

    1. Для ВМ replica уменьшили размер диска с 20 ГБ до 5 ГБ (в for_each-vm.tf).

```text

Error: Error while waiting operation to create instance: operation (id=fhmui2lulf7mspccopbs) failed: rpc error: code = ResourceExhausted desc = The limit on total size of network-hdd disks has exceeded for zone "ru-central1-a".

```
    2. Для ВМ web (создаваемых через count) изменили тип диска с network-hdd на network-ssd (в count-vm.tf). Это обошло ограничение по HDD.

```text

Error: Error while waiting operation to create instance: operation (id=fhmoiq1jnta58ka3hvav) failed: rpc error: code = ResourceExhausted desc = The limit on total size of network-hdd disks has exceeded for zone "ru-central1-a".
```

После этих изменений все 4 ВМ успешно создались.

### Результат

Все 4 ВМ работают: main, replica, web-1, web-2. У каждой ВМ есть публичный IP-адрес.

![Список ВМ](img/02-four-vms.png)
*Рис. 2: Список созданных ВМ (web-1, web-2, main, replica) в ЛК Yandex Cloud.*

## Задание 3: Диски и ВМ `storage`

В файле `disk_vm.tf` были созданы:
*   3 одинаковых виртуальных диска по 1 ГБ с помощью ресурса `yandex_compute_disk` и мета-аргумента `count`.
*   Одиночная ВМ `storage` с подключением этих дисков через блок `dynamic secondary_disk` и мета-аргумент `for_each`.

### Проблема с квотами

При создании в зоне `ru-central1-a` возникла ошибка:

```text
Error: Error while requesting API to create instance: ... rpc error: code = ResourceExhausted desc = The limit on total size of network-hdd disks has exceeded for zone "ru-central1-a".
```

Квота на диски в зоне `ru-central1-a` была исчерпана. Для решения проблемы все ресурсы для ВМ `storage` (диски, ВМ, подсеть) были перенесены в зону **`ru-central1-d`**, где квота была свободна.

### Код в `disk_vm.tf`

```hcl
# 3 одинаковых диска по 1 ГБ (в зоне ru-central1-d)
resource "yandex_compute_disk" "storage_disk" {
  count = 3
  name  = "storage-disk-${count.index + 1}"
  type  = "network-hdd"
  zone  = "ru-central1-d"
  size  = 1
}

# Одиночная ВМ storage (в зоне ru-central1-d)
resource "yandex_compute_instance" "storage" {
  name        = "storage"
  platform_id = "standard-v3"
  zone        = "ru-central1-d"
  
  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }
  
  boot_disk {
    initialize_params {
      image_id = "fd8sv3jk4lrj9b35doen"
      type     = "network-hdd"
      size     = 5
    }
  }
  
  scheduling_policy {
    preemptible = true
  }
  
  network_interface {
    subnet_id          = yandex_vpc_subnet.develop_d.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.example.id]
  }
  
  metadata = {
    serial-port-enable = 1
    ssh-keys           = "ubuntu:${file("~/.ssh/id_ed25519.pub")}"
  }
  
  dynamic "secondary_disk" {
    for_each = yandex_compute_disk.storage_disk
    content {
      disk_id = secondary_disk.value.id
    }
  }
}
```

### Результат

Все 3 диска и ВМ storage успешно созданы в зоне ru-central1-d.

![Диски storage](img/03-storage-disks.png)
*Рис. 3: Список дисков в ЛК Yandex Cloud (видны три диска `storage-disk` по 1 ГБ).*

## Задание 4: Генерация inventory-файла для Ansible

В файле `ansible.tf` был создан ресурс `local_file`, который с помощью функции `templatefile` генерирует inventory-файл `hosts.ini` на основе данных о созданных ВМ. В качестве шаблона использован файл `hosts.tftpl` (взят из демонстрации к лекции).

Inventory содержит три группы:
*   `[webservers]` — ВМ `web-1` и `web-2`.
*   `[databases]` — ВМ `main` и `replica`.
*   `[storage]` — ВМ `storage`.

Для каждой ВМ указаны `ansible_host` (внешний IP-адрес) и `fqdn` (полное доменное имя).

### Проблема при добавлении провайдера `local`

При первом запуске `terraform apply` после добавления файла `ansible.tf` возникла ошибка:

```text
Error: Inconsistent dependency lock file

The following dependency selections recorded in the lock file are
inconsistent with the current configuration:

    provider registry.terraform.io/hashicorp/local: required by this configuration but no version is selected

To update the locked dependency selections to match a changed
configuration, run:
terraform init -upgrade

```

**Причина:** для создания файла через `local_file` требуется провайдер `hashicorp/local`, который не был установлен ранее. Lock-файл (`.terraform.lock.hcl`) не содержал информации об этом провайдере.

**Решение:** выполнена команда `terraform init -upgrade`, которая обновила lock-файл и установила провайдер `local`. После этого `terraform apply` прошёл успешно.

### Код в `hosts.tftpl`

```ini
[webservers]
%{ for vm in webservers ~}
${vm.name} ansible_host=${vm.network_interface[0].nat_ip_address} fqdn=${vm.fqdn}
%{ endfor ~}

[databases]
%{ for vm in databases ~}
${vm.name} ansible_host=${vm.network_interface[0].nat_ip_address} fqdn=${vm.fqdn}
%{ endfor ~}

[storage]
storage ansible_host=${storage.network_interface[0].nat_ip_address} fqdn=${storage.fqdn}
```

### Код в ansible.tf

```hcl

resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/hosts.tftpl", {
    webservers = yandex_compute_instance.web
    databases  = values(yandex_compute_instance.db)
    storage    = yandex_compute_instance.storage
  })
  filename = "${path.module}/hosts.ini"
}
```

### Результат (содержимое hosts.ini)

```ini

[webservers]
web-1 ansible_host=51.250.86.77 fqdn=fhmg32musar4udqaiutp.auto.internal
web-2 ansible_host=51.250.8.71 fqdn=fhmd9vtg7mm0dmdteah7.auto.internal

[databases]
main ansible_host=51.250.79.130 fqdn=fhmh4j7vod512s519lte.auto.internal
replica ansible_host=51.250.13.191 fqdn=fhmef5nqkvqb157fqa58.auto.internal

[storage]
storage ansible_host=51.250.32.22 fqdn=fv4acvkcfn12gr4cepks.auto.internal
```

![Ansible inventory](img/04-ansible-inventory.png)
*Рис. 4: Содержимое файла `hosts.ini` (inventory для Ansible с тремя группами).*

## Задание 5* (Дополнительное): Output для списка ВМ

В файле `outputs.tf` был создан output, который собирает информацию о ВМ, созданных с помощью `count` (web) и `for_each` (db), в единый список словарей. Данные берутся напрямую из ресурсов, без хардкода.

### Код в `outputs.tf`

```hcl
output "vms_info" {
  value = concat(
    [
      for vm in yandex_compute_instance.web : {
        name = vm.name
        id   = vm.id
        fqdn = vm.fqdn
      }
    ],
    [
      for key, vm in yandex_compute_instance.db : {
        name = vm.name
        id   = vm.id
        fqdn = vm.fqdn
      }
    ]
  )
  description = "Информация о ВМ (web и db)"
}
```

### Результат

После выполнения terraform apply и команды terraform output был получен список, содержащий информацию о каждой ВМ:

```text

vms_info = [
  {
    "fqdn" = "fhmg32musar4udqaiutp.auto.internal"
    "id"   = "fhmg32musar4udqaiutp"
    "name" = "web-1"
  },
  {
    "fqdn" = "fhmd9vtg7mm0dmdteah7.auto.internal"
    "id"   = "fhmd9vtg7mm0dmdteah7"
    "name" = "web-2"
  },
  {
    "fqdn" = "fhmh4j7vod512s519lte.auto.internal"
    "id"   = "fhmh4j7vod512s519lte"
    "name" = "main"
  },
  {
    "fqdn" = "fhmef5nqkvqb157fqa58.auto.internal"
    "id"   = "fhmef5nqkvqb157fqa58"
    "name" = "replica"
  },
]
```
![Вывод terraform output](img/05-terraform-output.png)
*Рис. 5: Вывод `terraform output` со списком ВМ (web-1, web-2, main, replica).*

## Задание 6* (Дополнительное): Запуск ansible-playbook через null_resource

В файле `ansible.tf` был добавлен ресурс `null_resource`, который с помощью `local-exec` запускает `ansible-playbook` после создания inventory-файла.

### Код в `ansible.tf`

```hcl
resource "null_resource" "run_ansible" {
  depends_on = [local_file.ansible_inventory]
  
  provisioner "local-exec" {
    command = "ansible-playbook -i ${local_file.ansible_inventory.filename} playbook.yml"
  }
}
```

### Файл playbook.yml

```yaml

---
- name: Test playbook
  hosts: all
  gather_facts: no
  tasks:
    - name: Ping all hosts
      ansible.builtin.ping:
```

### Результат выполнения

При выполнении terraform apply был создан null_resource, который запустил ansible-playbook. Ansible попытался подключиться к ВМ, но получил ошибки:

```text

fatal: [main]: UNREACHABLE! => {"changed": false, "msg": "Failed to connect to the host via ssh: ssh_askpass: exec(/usr/bin/ssh-askpass): No such file or directory\r\nHost key verification failed."}
...
fatal: [web-1]: UNREACHABLE! => {"changed": false, "msg": "Failed to connect to the host via ssh: ssh: connect to host 51.250.86.77 port 22: Connection timed out"}
```

*Причина*: Ansible не смог подключиться к ВМ, так как:

    1. Не указан SSH-ключ (в inventory нет ansible_ssh_private_key_file).

    2. Не отключена проверка host key (нужно добавить ansible_ssh_common_args='-o StrictHostKeyChecking=no').

    3. У одной из ВМ (web-1) истекло время ожидания SSH (возможно, из-за проблем с сетью или ключами).

*Вывод*: null_resource и local-exec работают корректно (Ansible запускается). Для успешного подключения требуется дополнительная настройка SSH-доступа в inventory-файле или в ansible.cfg. Это выходит за рамки текущего задания, но демонстрирует механизм интеграции Terraform и Ansible.

![Ansible playbook](img/06-ansible-playbook.png)
*Рис. 6: Вывод `terraform apply` с запуском `ansible-playbook` через `null_resource` (задание 6*).*

## Задание 7* (Дополнительное): Удаление элементов из списков в terraform console

В `terraform console` был смоделирован объект `local.vpc` и применено выражение для удаления третьего элемента (индекса 2) из списков `subnet_ids` и `subnet_zones`.

### Выражение

```hcl
{
  network_id = "enp7i560tb28nageq0cc"
  subnet_ids = [for i, id in ["e9b0le401619ngf4h68n", "e2lbar6u8b2ftd7f5hia", "b0ca48coorjjq93u36pl", "fl8ner8rjsio6rcpcf0h"] : id if i != 2]
  subnet_zones = [for i, zone in ["ru-central1-a", "ru-central1-b", "ru-central1-c", "ru-central1-d"] : zone if i != 2]
}
```

### Результат

```hcl

{
  "network_id" = "enp7i560tb28nageq0cc"
  "subnet_ids" = [
    "e9b0le401619ngf4h68n",
    "e2lbar6u8b2ftd7f5hia",
    "fl8ner8rjsio6rcpcf0h",
  ]
  "subnet_zones" = [
    "ru-central1-a",
    "ru-central1-b",
    "ru-central1-d",
  ]
}
```
Третий элемент (b0ca48coorjjq93u36pl и ru-central1-c) успешно удален из обоих списков.

![terraform console](img/07-terraform-console.png)
*Рис. 7: Вывод `terraform console` с удалением третьего элемента из списков (задание 7*).*

## Задание 8* (Дополнительное): Ошибка в tpl-шаблоне

В предложенном шаблоне `bad_hosts.tftpl` были намеренно допущены две ошибки:

```ini
[webservers]
%{~ for i in webservers ~}
${i["name"]} ansible_host=${i["network_interface"][0]["nat_ip_address"] platform_id=${i["platform_id "]}}
%{~ endfor ~}
```

1. Пропущена закрывающая фигурная скобка }

После nat_ip_address отсутствует }, из-за чего Terraform не может корректно распарсить выражение. Ошибка:

```text

Error: Error in function call
Call to function "templatefile" failed: bad_hosts.tftpl:3,85-86: Invalid character; This character is not used within the language.
```

2. Лишний пробел в ключе platform_id

В i["platform_id "] есть пробел после platform_id. В Terraform это приведет к тому, что ключ не будет найден (или вызовет ошибку).
Исправленный шаблон (good_hosts.tftpl)

```ini

[webservers]
%{~ for i in webservers ~}
${i["name"]} ansible_host=${i["network_interface"][0]["nat_ip_address"]} platform_id=${i["platform_id"]}
%{~ endfor ~}
```

После исправления templatefile успешно отрендерил строку с данными ВМ (без ошибок).

![Ошибка и исправление tpl](img/08-tftpl-error-fixed.png)
*Рис. 8: Ошибка в `bad_hosts.tftpl` и успешный рендеринг исправленного `good_hosts.tftpl` (задание 8*).*

## Задание 9* (Дополнительное): Формирование списков в terraform console

В `terraform console` были написаны выражения для формирования двух списков.

### 1. Список от "rc01" до "rc99"

```hcl
[for i in range(1, 100) : "rc${format("%02d", i)}"]
```

*Результат*: список из 99 элементов от rc01 до rc99.

### 2. Список от "rc01" до "rc96" с пропусками

Нужно было пропустить номера, заканчивающиеся на 0, 7, 8, 9, за исключением rc19.

```hcl

[for i in range(1, 97) : "rc${format("%02d", i)}" if !contains(["0", "7", "8", "9"], substr(format("%02d", i), 1, 1)) || i == 19]
```

*Результат*: список, в котором отсутствуют номера rc10, rc17, rc18, rc20, rc27, rc28, rc29, rc30, rc37, rc38, rc39, rc40, rc47, rc48, rc49, rc50, rc57, rc58, rc59, rc60, rc67, rc68, rc69, rc70, rc77, rc78, rc79, rc80, rc87, rc88, rc89, rc90, но rc19 присутствует.

![terraform lists](img/09-terraform-lists.png)
*Рис. 9: Списки, сформированные в `terraform console` (задание 9*).*


В конце удаляем все созданные ресурсы

```bash
terraform destroy -auto-approve
```

![terraform destroy](img/10-terraform-destroy.png)
*Рис. 10: Успешное удаление всех созданных ресурсов командой `terraform destroy`.*

## Ссылки на репозитории с выполненными заданиями

GitHub: https://github.com/kseniya-volchitsa/devops-netology

GitLab: https://gitlab.com/vol4ica13131313/devops-netology
