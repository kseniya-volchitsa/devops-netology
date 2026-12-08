terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
  backend "s3" {
    endpoint                    = "https://storage.yandexcloud.net"
    bucket                      = "kseniya-bucket-final-sl87wd0i"
    region                      = "ru-central1"
    key                         = "vm/terraform.tfstate"
    access_key                  = var.access_key
    secret_key                  = var.secret_key
    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
  }
}

provider "yandex" {
  cloud_id                 = var.cloud_id
  folder_id                = var.folder_id
  zone                     = var.default_zone
  service_account_key_file = "/home/ksenyav/.authorized_key.json"
}

data "terraform_remote_state" "vpc" {
  backend = "s3"
  config = {
    endpoint                    = "https://storage.yandexcloud.net"
    bucket                      = "kseniya-bucket-final-sl87wd0i"
    region                      = "ru-central1"
    key                         = "vpc/terraform.tfstate"
    access_key                  = "var.access_key"
    secret_key                  = "var.secret_key"
    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
  }
}

module "vm" {
  source       = "../modules/yandex_compute_instance"
  env_name     = "marketing"
  network_id   = data.terraform_remote_state.vpc.outputs.network_id
  subnet_zones = ["ru-central1-a"]
  subnet_ids   = [data.terraform_remote_state.vpc.outputs.subnet_ids["0"]]
  instance_name  = "marketing"
  instance_count = 1
  image_family   = "ubuntu-2004-lts"
  public_ip      = true

  labels = {
    owner   = "kseniya"
    project = "marketing"
  }

  metadata = {
    user-data          = file("${path.module}/cloud-init.yml")
    serial-port-enable = 1
  }
}
