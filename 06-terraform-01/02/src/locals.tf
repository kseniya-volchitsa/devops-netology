locals {
  vm_web_name = "${var.vpc_name}-${var.vm_web_name_suffix}"
  vm_db_name  = "${var.vpc_name}-${var.vm_db_name_suffix}"
  
  # Общие metadata для всех ВМ (ssh-keys берется из переменной)
  metadata = merge(var.metadata, {
    "ssh-keys" = "ubuntu:${var.vms_ssh_root_key}"
  })
}
