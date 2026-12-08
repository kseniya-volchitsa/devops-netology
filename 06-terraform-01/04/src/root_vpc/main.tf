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
    key                         = "vpc/terraform.tfstate"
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

module "vpc" {
  source   = "../vpc"
  env_name = "develop-remote"
  subnets = [
    { zone = "ru-central1-a", cidr = "10.0.1.0/24" }
  ]
}

output "network_id" {
  value = module.vpc.network_id
}

output "subnet_ids" {
  value = module.vpc.subnet_ids
}
