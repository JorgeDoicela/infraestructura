terraform {
  required_version = ">= 1.12.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 7.0.0"
    }
  }

  # Backend GCS remoto en Google Cloud Storage
  # backend "gcs" {
  #   bucket = "personal-infra-tfstate-gcp"
  #   prefix = "gcp/prod"
  # }
}

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
  zone    = var.gcp_zone
}

module "network" {
  source            = "../../../modules/gcp/network"
  network_name      = "personal-net-gcp-prod"
  region            = var.gcp_region
  subnet_cidr       = "10.40.1.0/24"
  ssh_port          = var.ssh_port
  ssh_allowed_cidrs = var.ssh_allowed_cidrs
}

module "server" {
  source                   = "../../../modules/gcp/compute"
  server_name              = "personal-gcp-prod-01"
  machine_type             = var.machine_type
  image                    = var.image
  region                   = var.gcp_region
  zone                     = var.gcp_zone
  boot_disk_size_gb        = var.boot_disk_size_gb
  subnetwork_id            = module.network.subnetwork_id
  network_tags             = [module.network.edge_network_tag]
  ssh_public_key           = var.ssh_public_key
  enable_delete_protection = var.enable_delete_protection
  environment              = "prod"

  labels = {
    context = "personal"
  }
}
