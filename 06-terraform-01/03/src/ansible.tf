resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/hosts.tftpl", {
    webservers = yandex_compute_instance.web
    databases  = values(yandex_compute_instance.db)
    storage    = yandex_compute_instance.storage
  })
  filename = "${path.module}/hosts.ini"
}

resource "null_resource" "run_ansible" {
  depends_on = [local_file.ansible_inventory]
  
  provisioner "local-exec" {
    command = "ansible-playbook -i ${local_file.ansible_inventory.filename} playbook.yml"
  }
}
