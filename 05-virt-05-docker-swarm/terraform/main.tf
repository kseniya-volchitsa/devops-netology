terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

variable "yc_token" {}
variable "yc_cloud_id" {}
variable "yc_folder_id" {}

provider "yandex" {
  token     = var.yc_token
  cloud_id  = var.yc_cloud_id
  folder_id = var.yc_folder_id
  zone      = "ru-central1-a"
}

resource "yandex_compute_instance" "swarm_node" {
  count                     = 2
  name                      = "tf-swarm-${count.index == 0 ? "manager" : "worker-${count.index}"}"
  allow_stopping_for_update = true

  # Менеджер — standard-v2 (Cascade Lake) в зоне d,
  # воркер — standard-v1 (Broadwell) в зоне a: так машины созданы в облаке.
  platform_id = count.index == 0 ? "standard-v2" : "standard-v1"

  resources {
    core_fraction = count.index == 0 ? 20 : 100
    cores         = 2
    memory        = 2
  }

  boot_disk {
    initialize_params {
      image_id = "fd8ras32om01f74mlkhd"
      size     = 10
    }
  }

  network_interface {
    # Менеджер в подсети swarm-subnet-d, воркер — в swarm-subnet-a
    subnet_id          = count.index == 0 ? "fl8a255qucsfmktl7ig6" : "e9bi0vrgkegni9cf9vm5"
    nat                = true
    security_group_ids = ["enpj7tveskgt01oatm3d"]
  }

  metadata = {
    ssh-keys = "yc-user:${file("~/.ssh/id_ed25519.pub")}"
  }
}

output "manager_ip" {
  value = yandex_compute_instance.swarm_node[0].network_interface[0].nat_ip_address
}

output "worker_ip" {
  value = yandex_compute_instance.swarm_node[1].network_interface[0].nat_ip_address
}
