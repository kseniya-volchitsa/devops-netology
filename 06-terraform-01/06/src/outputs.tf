output "vm_public_ip" {
  value = yandex_compute_instance.this.network_interface[0].nat_ip_address
}

output "mysql_cluster_id" {
  value = yandex_mdb_mysql_cluster.this.id
}

output "registry_id" {
  value = yandex_container_registry.this.id
}
