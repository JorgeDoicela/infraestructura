terraform {
  required_version = ">= 1.12.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 7.0.0"
    }
  }

  # Backend remoto compatible con S3 en OCI Object Storage
  # backend "s3" {
  #   bucket                      = "personal-infra-tfstate-oci"
  #   key                         = "oci/prod/terraform.tfstate"
  #   region                      = "us-ashburn-1"
  #   endpoints                   = { s3 = "https://<namespace>.compat.objectstorage.us-ashburn-1.oraclecloud.com" }
  #   skip_region_validation      = true
  #   skip_credentials_validation = true
  #   skip_requesting_account_id  = true
  #   use_path_style              = true
  # }
}

provider "oci" {
  region = var.oci_region
}

module "network" {
  source            = "../../../modules/oci/network"
  compartment_ocid  = var.compartment_ocid
  network_name      = "personal-net-oci-prod"
  dns_label         = "personaloci"
  vcn_cidr          = "10.50.0.0/16"
  subnet_cidr       = "10.50.1.0/24"
  ssh_port          = var.ssh_port
  ssh_allowed_cidrs = var.ssh_allowed_cidrs

  tags = {
    context     = "personal"
    environment = "prod"
  }
}

module "server" {
  source              = "../../../modules/oci/compute"
  compartment_ocid    = var.compartment_ocid
  server_name         = "personal-oci-prod-01"
  shape               = var.shape
  ocpus               = var.ocpus
  memory_in_gbs       = var.memory_in_gbs
  boot_volume_size_gb = var.boot_volume_size_gb
  ubuntu_version      = var.ubuntu_version
  custom_image_ocid   = var.custom_image_ocid
  subnet_id           = module.network.subnet_id
  nsg_ids             = [module.network.nsg_id]
  ssh_public_key      = var.ssh_public_key
  environment         = "prod"

  tags = {
    context     = "personal"
    environment = "prod"
  }
}
