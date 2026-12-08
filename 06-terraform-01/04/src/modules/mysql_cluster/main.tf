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
