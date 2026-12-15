# Итоговый проект: Web-приложение в Yandex Cloud

**Студент:** Ксения Волчица  
**Дата выполнения:** 15.12.2026

## Цель проекта

Развернуть web-приложение для работы в облачной инфраструктуре Yandex Cloud с использованием Terraform, Docker, Docker Compose и managed MySQL.

## Чек-лист выполненных задач

- [x] **Задание 1:** Инфраструктура в Yandex Cloud (VPC, подсети, security groups, VM, MySQL, Container Registry).
- [x] **Задание 2:** Установка Docker и Docker Compose через cloud-init.
- [x] **Задание 3:** Dockerfile с мультисборкой, сборка и пуш образа в Container Registry.
- [x] **Задание 4:** Связка приложения в контейнере с MySQL в Yandex Cloud.
- [ ] **Задание 5***: LockBox (опционально).

## Задание 1: Инфраструктура в Yandex Cloud

Вся инфраструктура описана в Terraform (папка `src/`). Используется remote state в S3-бакете `kseniya-terraform-state` с блокировками (`use_lockfile = true`).

### Созданные ресурсы

- **VPC** `final-project`
- **Подсеть** `final-project-subnet` (10.0.1.0/24, зона `ru-central1-a`)
- **Security group** `final-project-sg` с правилами:
  - 22 (SSH)
  - 80 (HTTP)
  - 443 (HTTPS)
  - 5000 (App)
- **ВМ** `final-project-vm` (Ubuntu 22.04, 2 vCPU, 2 ГБ RAM, прерываемая)
- **MySQL-кластер** `final-project-mysql` (8.0, `b1.medium`, 10 ГБ SSD)
- **База данных** `appdb`
- **Пользователь** `app`
- **Container Registry** `final-project-registry`

### Код Terraform

**`providers.tf`**

```hcl
terraform {
  required_version = ">=1.12.0"

  backend "s3" {
    bucket = "kseniya-terraform-state"
    key    = "final-project/terraform.tfstate"
    region = "ru-central1"

    use_lockfile = true

    endpoints = {
      s3 = "https://storage.yandexcloud.net"
    }

    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.261.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9.0"
    }
  }
}

provider "yandex" {
  cloud_id                 = var.cloud_id
  folder_id                = var.folder_id
  zone                     = var.default_zone
  service_account_key_file = "/home/ksenyav/.authorized_key.json"
}
```

*`main.tf (основные ресурсы)`*

```hcl

# VPC
resource "yandex_vpc_network" "this" {
  name = var.vpc_name
}

resource "yandex_vpc_subnet" "this" {
  name           = "${var.vpc_name}-subnet"
  zone           = var.default_zone
  network_id     = yandex_vpc_network.this.id
  v4_cidr_blocks = [var.subnet_cidr]
}

# Security Group
resource "yandex_vpc_security_group" "this" {
  name       = "${var.vpc_name}-sg"
  network_id = yandex_vpc_network.this.id

  ingress {
    protocol       = "TCP"
    description    = "SSH"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 22
  }

  ingress {
    protocol       = "TCP"
    description    = "HTTP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 80
  }

  ingress {
    protocol       = "TCP"
    description    = "HTTPS"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 443
  }

  ingress {
    protocol       = "TCP"
    description    = "App"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 5000
  }

  egress {
    protocol       = "ANY"
    description    = "All egress"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }
}

# VM
resource "yandex_compute_instance" "this" {
  name        = "${var.vpc_name}-vm"
  platform_id = "standard-v3"
  zone        = var.default_zone

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
    }
  }

  scheduling_policy {
    preemptible = true
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.this.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.this.id]
  }

  metadata = {
    user-data          = data.template_file.cloudinit.rendered
    serial-port-enable = 1
  }
}

data "yandex_compute_image" "ubuntu" {
  family = var.vm_image_family
}

data "template_file" "cloudinit" {
  template = file("${path.module}/cloud-init.yml")
  vars = {
    ssh_key = var.ssh_public_key
  }
}

# MySQL
resource "yandex_mdb_mysql_cluster" "this" {
  name        = "${var.vpc_name}-mysql"
  environment = "PRESTABLE"
  network_id  = yandex_vpc_network.this.id
  version     = var.mysql_version

  resources {
    resource_preset_id = "b1.medium"
    disk_type_id       = "network-ssd"
    disk_size          = 10
  }

  host {
    zone      = var.default_zone
    subnet_id = yandex_vpc_subnet.this.id
  }
}

resource "yandex_mdb_mysql_database" "this" {
  cluster_id = yandex_mdb_mysql_cluster.this.id
  name       = var.mysql_db_name
}

resource "yandex_mdb_mysql_user" "this" {
  cluster_id = yandex_mdb_mysql_cluster.this.id
  name       = var.mysql_user
  password   = var.mysql_password

  permission {
    database_name = yandex_mdb_mysql_database.this.name
    roles         = ["ALL"]
  }
}

# Container Registry
resource "yandex_container_registry" "this" {
  name      = "${var.vpc_name}-registry"
  folder_id = var.folder_id
}
```

### Результат применения Terraform

![Terraform apply](img/03-terraform-apply.png)
*Рис. 3: Успешное создание инфраструктуры (`Apply complete! Resources: 8 added`).*

![ВМ в облаке](img/04-vms-in-cloud.png)
*Рис. 4: Список ВМ в ЛК Yandex Cloud (`final-project-vm`, IP 51.250.10.208).*

![Security group](img/05-security-groups.png)
*Рис. 5: Security group `final-project-sg` с правилами 22, 80, 443, 5000.*

![MySQL-кластер](img/06-mysql-cluster.png)
*Рис. 6: MySQL-кластер `final-project-mysql` (Alive, 8.0).*

![Container Registry](img/07-container-registry.png)
*Рис. 7: Container Registry `final-project-registry` (Active).*

## Задание 2: Установка Docker и Docker Compose через cloud-init

### *`Файл cloud-init.yml:`*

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
  - docker.io
  - docker-compose
  - python3-pip

runcmd:
  - systemctl enable --now docker
  - usermod -aG docker ubuntu
```

Примечание: пакет docker-compose в Ubuntu 22.04 не устанавливает docker compose (v2). Пришлось доустановить docker-compose-v2 вручную. В cloud-init можно было указать docker-compose-v2, но для учебного задания оставлено как есть.

![Docker на ВМ](img/09-docker-on-vm.png)
*Рис. 9: Docker 29.1.3 и Docker Compose 2.40.3 на ВМ.*

## Задание 3: Dockerfile и Container Registry

### *Dockerfile (мультисборка)*

```dockerfile

# Stage 1: Builder
FROM python:3.11-slim AS builder

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

# Stage 2: Runtime
FROM python:3.11-slim

WORKDIR /app

COPY --from=builder /root/.local /root/.local
COPY app.py .

ENV PATH=/root/.local/bin:$PATH

EXPOSE 5000

CMD ["python", "app.py"]
```

### *Приложение (app.py)*

```python

from flask import Flask
import os
import pymysql

app = Flask(__name__)

@app.route('/')
def index():
    try:
        connection = pymysql.connect(
            host=os.environ.get('DB_HOST', 'localhost'),
            user=os.environ.get('DB_USER', 'app'),
            password=os.environ.get('DB_PASSWORD', 'password123'),
            database=os.environ.get('DB_NAME', 'test'),
            charset='utf8mb4',
            cursorclass=pymysql.cursors.DictCursor
        )
        with connection.cursor() as cursor:
            cursor.execute("SELECT VERSION()")
            result = cursor.fetchone()
        connection.close()
        return f"Hello from Flask! MySQL version: {result['VERSION()']}"
    except Exception as e:
        return f"Hello from Flask! (DB connection error: {e})"

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
```

### *Локальный тест*

![Docker локально](img/01-docker-local.png)
*Рис. 1: Сборка образа и запуск контейнеров `docker-app-1` и `docker-mysql-1` локально.*

![curl локально](img/02-curl-local.png)
*Рис. 2: Ответ приложения локально (`Hello from Flask! MySQL version: 8.0.46`).*

### *Пуш в Container Registry*

![docker push](img/08-docker-push.png)
*Рис. 8: Успешный пуш образа в Container Registry.*

## Задание 4: Связка приложения с MySQL в Yandex Cloud

На ВМ запущен контейнер с приложением, подключенным к MySQL-кластеру:

```bash

docker run -d --name app \
  -p 5000:5000 \
  -e DB_HOST=rc1a-qt1af40jrtolsr4m.mdb.yandexcloud.net \
  -e DB_USER=app \
  -e DB_PASSWORD=<пароль> \
  -e DB_NAME=appdb \
  cr.yandex/crpkn5jv28vgjrvuf502/app:latest
```

### Проверка на ВМ:

![Приложение на ВМ](img/10-app-on-vm.png)
*Рис. 10: Контейнер `app` запущен, `curl` выводит версию MySQL.*

### Проверка с публичного IP:

![curl с публичного IP](img/11-curl-public-ip.png)
*Рис. 11: Приложение доступно по публичному IP `51.250.10.208:5000`.*

## Удаление ресурсов

После проверки все ресурсы были удалены командой `terraform destroy`.

**Примечание:** при первом запуске `terraform destroy` возникла ошибка при удалении Container Registry:

```
Error: Failed to Delete resource
Error while requesting API to delete registry: ... Registry crpkn5jv28vgjrvuf502 is not empty, you must delete all images first
```


Это связано с тем, что в реестре оставался образ `app:latest`. Образ был удалён вручную командой:

```bash
yc container image delete crpa1s9cc4esovv96kjl
```

После этого terraform destroy был выполнен повторно и успешно завершён.

![terraform destroy](img/12-terraform-destroy.png)
*Рис. 12: Успешное удаление всех ресурсов командой `terraform destroy`.*

## Ссылки на репозитории с выполненным проектом

GitHub: https://github.com/kseniya-volchitsa/devops-netology/tree/terraform-06/06-terraform-01/06

GitLab: https://gitlab.com/vol4ica13131313/devops-netology/-/tree/terraform-06/06-terraform-01/06
