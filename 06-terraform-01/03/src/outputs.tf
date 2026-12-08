output "vms_info" {
  value = concat(
    [
      for vm in yandex_compute_instance.web : {
        name = vm.name
        id   = vm.id
        fqdn = vm.fqdn
      }
    ],
    [
      for key, vm in yandex_compute_instance.db : {
        name = vm.name
        id   = vm.id
        fqdn = vm.fqdn
      }
    ]
  )
  description = "Информация о ВМ (web и db)"
}
