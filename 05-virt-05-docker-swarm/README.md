# Домашнее задание к занятию 6. «Оркестрация кластером Docker контейнеров на примере Docker Swarm»

## Задача 1

Создан Docker Swarm-кластер в Yandex Cloud. Кластер состоит из одной мастер-ноды и одной рабочей ноды (из-за квоты на HDD-диски в 20 ГБ, создание третьей ноды было невозможно без увеличения квоты).

**1. Создание виртуальных машин:**
```bash
yc compute instance create \
  --name swarm-manager \
  --zone ru-central1-a \
  --network-interface subnet-name=swarm-subnet-a,nat-ip-version=ipv4 \
  --create-boot-disk image-folder-id=standard-images,image-family=ubuntu-2204-lts,size=10 \
  --memory 2 --cores 2 --core-fraction 20 \
  --ssh-key ~/.ssh/id_ed25519.pub

yc compute instance create \
  --name swarm-worker-1 \
  --zone ru-central1-a \
  --network-interface subnet-name=swarm-subnet-a,nat-ip-version=ipv4 \
  --create-boot-disk image-folder-id=standard-images,image-family=ubuntu-2204-lts,size=10 \
  --memory 2 --cores 2 --core-fraction 20 \
  --ssh-key ~/.ssh/id_ed25519.pub
```
**2. Установка Docker на каждую ВМ:**
```bash
sudo apt update && sudo apt install -y docker.io
sudo usermod -aG docker $USER
newgrp docker
```
**3. Инициализация Swarm на мастере:**

```bash
docker swarm init --advertise-addr 10.10.0.4
```

**4. Присоединение воркера:**

```bash
docker swarm join --token SWMTKN-1-... 10.10.0.4:2377
```
**5. Проверка кластера:**

```bash
docker node ls
```

![Список нод Swarm](img/01-swarm-nodes.png)

## Задача 2 (*)

Python-приложение из предыдущего домашнего задания развернуто в Swarm-кластере.

**1. Создан локальный registry в Swarm:**

```bash
docker service create --name registry --publish published=5000,target=5000 registry:2
```

**2. Собран и загружен образ приложения:**

```bash
sudo docker build -f Dockerfile.python -t 127.0.0.1:5000/shvirtd-example:swarm .
sudo docker push 127.0.0.1:5000/shvirtd-example:swarm
```

**3. Создан stack.yaml для деплоя:**

```yaml
version: '3.8'
services:
  web:
    image: 127.0.0.1:5000/shvirtd-example:swarm
    ports:
      - "8090:5000"
    environment:
      DB_HOST: db
      DB_USER: app
      DB_PASSWORD: QwErTy1234
      DB_NAME: virtd
    deploy:
      replicas: 2
      restart_policy:
        condition: on-failure
    networks:
      - backend

  db:
    image: mysql:8
    environment:
      MYSQL_ROOT_PASSWORD: YtReWq4321
      MYSQL_DATABASE: virtd
      MYSQL_USER: app
      MYSQL_PASSWORD: QwErTy1234
    deploy:
      placement:
        constraints: [node.role == manager]
    networks:
      - backend

networks:
  backend:
    driver: overlay
```
**4. Деплой стека:**

```bash
docker stack deploy -c stack.yaml myapp
```
**5. Проверка сервисов:**

```bash
docker stack services myapp
```
![Стек в Swarm](img/02-swarm-stack.png)

Обе реплики web и db запущены.

**6. Проверка доступности приложения:**

```bash
curl http://127.0.0.1:8090
```

(Приложение возвращает предупреждение о неверном порте, так как в Swarm-стеке не используется Nginx/HAProxy из proxy.yaml. Для учебного задания это допустимо — главное, что сервис запущен и отвечает).

**7. Удаление стенда:**

```bash
docker stack rm myapp
docker service rm registry
```

```bash

```

