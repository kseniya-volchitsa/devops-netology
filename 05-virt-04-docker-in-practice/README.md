# Домашнее задание к занятию 5. «Практическое применение Docker»

## Задача 0

Убедился, что старая версия `docker-compose` (с тире) отсутствует, а новая `docker compose` (с пробелом) установлена и работает.

```bash
$ docker-compose --version
bash: /usr/bin/docker-compose: Нет такого файла или каталога

$ docker compose version
Docker Compose version 2.26.1-4
```

![Проверка версий Docker Compose](img/00-check-compose.png)

## Задача 1

Создан файл Dockerfile.python с использованием multistage-сборки. Также создан .dockerignore для исключения лишних файлов.

Dockerfile.python:

```dockerfile

# Stage 1: Builder
FROM python:3.12-slim AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --user -r requirements.txt

# Stage 2: Runtime
FROM python:3.12-slim
WORKDIR /app
COPY --from=builder /root/.local /root/.local
COPY . .
ENV PATH=/root/.local/bin:$PATH
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "5000"]
```

Успешная сборка образа:
```bash

docker build -f Dockerfile.python -t shvirtd-example:test .
```

![Сборка образа](img/01-docker-build-python.png)

## Задача 2 (*)

Создан реестр в Yandex Cloud, образ собран и загружен, проведено сканирование на уязвимости.

```bash

yc container registry create --name test
yc container registry configure-docker
docker tag shvirtd-example:test cr.yandex/<ID_реестра>/shvirtd-example:v1
docker push cr.yandex/<ID_реестра>/shvirtd-example:v1
yc container image scan <ID_образа>
```

![Сканирование образа](img/02-registry-scan.png)

## Задача 3

Создан файл `compose.yaml`, объединяющий сервисы `web`, `db` и подключающий `proxy.yaml` через `include`. Секретные данные (пароли, имя базы) вынесены в файл `.env` и передаются через переменные.

**compose.yaml:**
```yaml
include:
  - proxy.yaml

services:
  web:
    build:
      context: .
      dockerfile: Dockerfile.python
    restart: always
    environment:
      DB_HOST: db
      DB_USER: ${MYSQL_USER}
      DB_PASSWORD: ${MYSQL_PASSWORD}
      DB_NAME: ${MYSQL_DATABASE}
    networks:
      backend:
        ipv4_address: 172.20.0.5
    depends_on:
      - db

  db:
    image: mysql:8
    restart: always
    env_file: .env
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
    networks:
      backend:
        ipv4_address: 172.20.0.10

networks:
  backend:
    driver: bridge
    ipam:
      config:
        - subnet: 172.20.0.0/24 
```


Проверка работы (локально):

```bash

$ curl -L http://127.0.0.1:8090
"TIME: 2026-12-01 18:54:50, IP: 127.0.0.1"
```

![Проверка curl](img/03-compose-curl.png)

Проверка базы данных (локально):

```sql

mysql> use virtd;
mysql> SELECT * from requests LIMIT 10;
```

![SQL запрос](img/03-sql-query.png)

## Задача 4

Проект развернут на виртуальной машине в Yandex Cloud с помощью bash-скрипта `deploy.sh`.

**Скрипт `deploy.sh`:**
```bash
#!/bin/bash
cd /opt
git clone https://github.com/kseniya-volchitsa/shvirtd-example-python.git
cd shvirtd-example-python
docker compose up -d
```

Проверка через check-host.net:
Сервис доступен по адресу http://51.250.71.142:8090. Трафик проходит по цепочке Nginx → HAProxy → FastAPI → MySQL.

![Проверка check-host](img/04-check-host.png)

SQL-запрос на удаленной ВМ:

```sql

mysql> use virtd;
mysql> SELECT * from requests LIMIT 10;
```

В таблице видны записи как с локального IP (127.0.0.1), так и с внешних IP (результаты проверки check-host.net).

![SQL запрос на ВМ](img/04-sql-remote.png)

## Задача 5 (*)

Настроен скрипт `backup.sh`, который запускает контейнер с `mysqldump` в сети `backend` и сохраняет дампы в `/opt/backup`.

**Финальный скрипт `backup.sh`:**
```bash
#!/bin/bash

# Подгружаем переменные окружения из .env
source /opt/shvirtd-example-python/.env

BACKUP_DIR="/opt/backup"
mkdir -p $BACKUP_DIR
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Используем полный путь к docker, чтобы cron его нашёл. 
# Пароль передается через MYSQL_PWD, чтобы не светить его в открытом виде.
/usr/bin/docker run --rm --network shvirtd-example-python_backend \
  -v $BACKUP_DIR:/backup \
  -e MYSQL_PWD=${MYSQL_ROOT_PASSWORD} \
  mysql:8 \
  mysqldump -h db -u root ${MYSQL_DATABASE} > $BACKUP_DIR/dump_$TIMESTAMP.sql 2>> /opt/backup/cron_debug.log
```

Настроен cron для выполнения раз в минуту:
```text

* * * * * /opt/shvirtd-example-python/backup.sh >> /opt/backup/cron.log 2>&1
```

В папке /opt/backup появились резервные копии с разным временем (каждую минуту создается новый файл).

![Резервные копии](img/05-backup-files.png)

## Задача 6

Скачан образ `hashicorp/terraform:latest`. Для извлечения бинарного файла `/bin/terraform` на локальную машину использовалась связка `dive` (для поиска точного пути в слоях) и `docker save` (для сохранения образа в архив с последующей распаковкой).

**1. Поиск пути к бинарнику с помощью `dive`:**
```bash
dive hashicorp/terraform:latest
```

**2. Извлечение бинарника через docker save и tar:**
```bash
# Сохраняем образ в архив
docker save hashicorp/terraform:latest -o terraform.tar

# Распаковываем архив
mkdir -p terraform_extract
tar -xf terraform.tar -C terraform_extract

# Ищем слой, содержащий бинарник, и извлекаем его
# (слой находится в terraform_extract/blobs/sha256/)
for f in terraform_extract/blobs/sha256/*; do
    if file "$f" | grep -q "gzip compressed data"; then
        if tar -tzf "$f" 2>/dev/null | grep -q "bin/terraform"; then
            tar -xzf "$f" -C . bin/terraform
            break
        fi
    fi
done
```

**3. Проверка работоспособности:**
```bash
chmod +x ./bin/terraform
./bin/terraform --version
```

**Результат:**
```text
Terraform v1.17.2
on linux_amd64
```

![Бинарник Terraform](img/06-terraform-binary.png)

# Правила приема

Домашнее задание выполнено в файле readme.md в GitHub- и GitLab-репозиториях. 
Ссылка на GitHub: https://github.com/kseniya-volchitsa/devops-netology 
Ссылка на GitLab: https://gitlab.com/vol4ica13131313/devops-netology

