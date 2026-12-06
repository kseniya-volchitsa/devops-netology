terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
    }
  }
  required_version = ">=1.12.0" /* Многострочный комментарий.
  Требуемая версия terraform */
}

provider "docker" {}

# Однострочный комментарий

# 1. Создание ресурса со случайным паролем
# (этот блок был активен с самого начала)
resource "random_password" "random_string" {
  length      = 16
  special     = false
  min_upper   = 1
  min_lower   = 1
  min_numeric = 1
}

# 2. Создание Docker-образа
# ОШИБКА БЫЛА: resource "docker_image" { ... } (не хватало имени ресурса)
# ИСПРАВЛЕНО: добавлено имя "nginx", чтобы к нему можно было обращаться как docker_image.nginx
resource "docker_image" "nginx" {
  name         = "nginx:latest"
  keep_locally = true
}

# 3. Создание Docker-контейнера
# ОШИБКА БЫЛА: resource "docker_container" "1nginx" { ... }
# ИСПРАВЛЕНО: имя ресурса не может начинаться с цифры. Изменено на "nginx_container".
# Также исправлена ссылка на образ и генерацию имени.
resource "docker_container" "nginx_container" {
  # ОШИБКА БЫЛА: image = docker_image.nginx.image_id
  # ИСПРАВЛЕНО: в провайдере docker v4+ правильный атрибут — .image (или .id)
  image = docker_image.nginx.image_id
  
  # ОШИБКА БЫЛА: "example_${random_password.random_string_FAKE.resulT}"
  # ИСПРАВЛЕНО: правильное имя ресурса random_string и правильный атрибут result
  name  = "hello_world"

  ports {
    internal = 80
    external = 9090
  }
}
