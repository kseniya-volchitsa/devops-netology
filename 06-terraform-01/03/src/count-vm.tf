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
      image_id = "fd8sv3jk4lrj9b35doen" # ubuntu-2004-lts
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
