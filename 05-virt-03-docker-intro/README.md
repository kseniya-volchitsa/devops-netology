# Домашнее задание к занятию 4 «Оркестрация группой Docker контейнеров на примере Docker Compose»

## Задача 1

Создан кастомный образ `custom-nginx:1.0.0` на основе `nginx:1.29.0`. В `Dockerfile` заменена дефолтная индекс-страница.

```dockerfile
FROM nginx:1.29.0
RUN echo '<html><head>Hey, Netology</head><body><h1>I will be DevOps Engineer!</h1></body></html>' > /usr/share/nginx/html/index.html
```
Сборка образа:

```bash

docker build -t custom-nginx:1.0.0 .
```
Публикация на Docker Hub не выполнялась, так как нет аккаунта.

![Сборка образа](img/01-docker-build.png)

## Задача 2

Запуск контейнера, переименование и проверка:

```bash

docker run -d --name "volchitsa-kseniya-andreevna-custom-nginx-t2" -p 127.0.0.1:8081:80 custom-nginx:1.0.0
docker rename "volchitsa-kseniya-andreevna-custom-nginx-t2" custom-nginx-t2
date +"%d-%m-%Y %T.%N %Z" ; sleep 0.150 ; docker ps ; ss -tlpn | grep 127.0.0.1:8081 ; docker logs custom-nginx-t2 -n1 ; docker exec -it custom-nginx-t2 base64 /usr/share/nginx/html/index.html
curl http://127.0.0.1:8081
```
(Использован порт 8081, так как порт 8080 был занят другим процессом java).

![Запуск и проверка контейнера](img/02-docker-run-and-verify.png)

## Задача 3

1. Подключение к потоку ввода-вывода и остановка:

```bash

docker attach custom-nginx-t2
# Нажата комбинация Ctrl-C
docker ps -a
```
Контейнер остановился, потому что docker attach подключается к основному процессу (PID 1) внутри контейнера (nginx). Ctrl-C отправляет сигнал SIGINT, который завершает этот процесс, и контейнер останавливается.

![Остановка контейнера](img/03.1-attach-and-stop.png)

2. Редактирование конфига:
Внутри контейнера был установлен nano, изменен порт в /etc/nginx/conf.d/default.conf с 80 на 81 для IPv4 и IPv6, выполнена перезагрузка nginx -s reload.

![Редактирование конфига](img/03.2-edit-config.png)

3. Проблема с портом:
После изменения порта внутри контейнера на 81, curl на хост-порт 8081 перестал работать.

```
bash

ss -tlpn | grep 127.0.0.1:8081
docker port custom-nginx-t2
curl http://127.0.0.1:8081
```

Суть проблемы: Docker пробрасывает трафик с хоста на 80-й порт контейнера (согласно флагу -p 127.0.0.1:8081:80). Так как nginx теперь слушает 81-й порт, трафик на 80-й порт не обрабатывается, и соединение разрывается.

https://img/03.3-port-problem.png

Удаление контейнера без остановки:

```
bash

docker rm -f custom-nginx-t2
```

![Проблема с портом](img/03.3-port-problem.png)

## Задача 4

Созданы два контейнера (CentOS и Debian) с монтированием текущей директории в /data. В первый контейнер записан файл, на хосте создан второй файл. Во втором контейнере видны оба файла.

```bash

docker run -d --name centos-container -v $(pwd):/data buluma/centos:6 tail -f /dev/null
docker run -d --name debian-container -v $(pwd):/data debian:latest tail -f /dev/null
docker exec -it centos-container touch /data/centos_file.txt
sudo chown ksenyav:ksenyav centos_file.txt
echo "Привет из CentOS" > centos_file.txt
echo "Привет с хоста Debian" > host_file.txt
docker exec -it debian-container ls -la /data
docker exec -it debian-container cat /data/centos_file.txt /data/host_file.txt
```

![Совместное использование директории](img/04-shared-volume.png)

## Задача 5

1. Запуск docker compose up -d:
Был запущен только файл compose.yaml (Portainer). Файл docker-compose.yaml был проигнорирован, так как по умолчанию Docker Compose ищет файл с именем compose.yaml.

![Запуск только compose.yaml](img/05.1-compose-only-portainer.png)

2. Запуск обоих файлов:
В compose.yaml была добавлена директива include, которая подключила docker-compose.yaml. После этого запустились оба контейнера (Portainer и registry).

![Запуск обоих сервисов](img/05.2-compose-both-services.png)

3. Заливка образа в локальный registry:

```bash

docker tag custom-nginx:1.0.0 127.0.0.1:5000/custom-nginx:latest
docker push 127.0.0.1:5000/custom-nginx:latest
```

![Заливка образа в registry](img/05.3-registry-push.png)

4. Настройка Portainer и деплой стека:
Через веб-интерфейс Portainer создан администратор, задеплоен стек nginx-stack с образом из локального registry.

![Стек в Portainer](img/05.4-portainer-stack.png)

5. Просмотр контейнера через Inspect:
В Portainer открыт контейнер nginx-stack-nginx-1, вкладка Inspect, режим <> Tree, поле Config (от AppArmorProfile до Driver).

![Inspect контейнера](img/05.5-portainer-inspect.png)

6. Удаление манифеста и предупреждение:
После удаления compose.yaml и выполнения docker compose up -d появилось предупреждение:
WARN[0000] /tmp/netology/docker/task5/docker-compose.yaml: the attribute 'version' is obsolete, it will be ignored...
Суть предупреждения: Docker Compose v2 больше не использует атрибут version в YAML-файлах, он игнорируется. Предупреждение просит удалить строку version: "3" для избежания путаницы.

Погашение проекта одной командой:

```bash

docker compose down
```

![Предупреждение и down](img/05.6-compose-warning-down.png)

# Правила приема

Домашнее задание выполнено в файле readme.md в GitHub- и GitLab-репозиториях. 
Ссылка на GitHub: https://github.com/kseniya-volchitsa/devops-netology 
Ссылка на GitLab: https://gitlab.com/vol4ica13131313/devops-netology

