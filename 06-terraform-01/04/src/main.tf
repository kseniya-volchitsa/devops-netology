# Вызов модуля vpc с передачей списка подсетей
module "vpc_dev" {
  source   = "./vpc"
  env_name = "develop"
  subnets = [
    { zone = "ru-central1-a", cidr = "10.0.1.0/24" }
  ]
}

# Data source для рендеринга cloud-init с переменной SSH-ключа
data "template_file" "cloudinit" {
  template = file("${path.module}/cloud-init.yml")
  vars = {
    ssh_key = var.vms_ssh_root_key
  }
}

# Первая ВМ (marketing)
module "marketing_vm" {
  source         = "./modules/yandex_compute_instance"
  env_name       = "marketing"
  network_id     = module.vpc_dev.network_id
  subnet_zones   = ["ru-central1-a"]
  subnet_ids     = [module.vpc_dev.subnet_ids["0"]]
  instance_name  = "marketing"
  instance_count = 1
  image_family   = "ubuntu-2004-lts"
  public_ip      = true

  labels = {
    owner   = "kseniya"
    project = "marketing"
  }

  metadata = {
    user-data          = data.template_file.cloudinit.rendered
    serial-port-enable = 1
  }
}

# Вторая ВМ (analytics)
module "analytics_vm" {
  source         = "./modules/yandex_compute_instance"
  env_name       = "analytics"
  network_id     = module.vpc_dev.network_id
  subnet_zones   = ["ru-central1-a"]
  subnet_ids     = [module.vpc_dev.subnet_ids["0"]]
  instance_name  = "analytics"
  instance_count = 1
  image_family   = "ubuntu-2004-lts"
  public_ip      = true

  labels = {
    owner   = "kseniya"
    project = "analytics"
  }

  metadata = {
    user-data          = data.template_file.cloudinit.rendered
    serial-port-enable = 1
  }
}

# Кластер MySQL (сначала с одним хостом)
#module "mysql_cluster" {
#  source       = "./modules/mysql_cluster"
#  cluster_name = "example"
#  network_id   = module.vpc_dev.network_id
#  subnet_id    = module.vpc_dev.subnet_ids["0"]
#  ha           = true
#}

# База данных и пользователь
#module "mysql_db" {
#  source        = "./modules/mysql_db"
#  cluster_id    = module.mysql_cluster.cluster_id
#  db_name       = "test"
#  user_name     = "app"
#  user_password = "password123"
#}
#
