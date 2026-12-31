variable "cloud_id" {
  type        = string
  description = "Yandex Cloud ID"
}

variable "folder_id" {
  type        = string
  description = "Yandex Cloud Folder ID"
}

variable "region" {
  type        = string
  default     = "ru-central1"
  description = "Yandex Cloud region"
}

variable "default_zone" {
  type        = string
  default     = "ru-central1-d"
  description = "Default availability zone"
}

variable "service_account_key_file" {
  type        = string
  description = "Path to authorized service account key JSON file"
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to SSH public key for Kubernetes nodes"
}

# --- Network ---
variable "vpc_name" {
  type        = string
  default     = "netology-vpc"
  description = "VPC network name"
}

variable "public_subnets" {
  type = map(object({
    zone = string
    cidr = string
  }))
  default = {
    "public-a" = {
      zone = "ru-central1-a"
      cidr = "192.168.10.0/24"
    }
    "public-d" = {
      zone = "ru-central1-d"
      cidr = "192.168.11.0/24"
    }
    "public-e" = {
      zone = "ru-central1-e"
      cidr = "192.168.12.0/24"
    }
  }
  description = "Public subnets across 3 availability zones for K8s"
}

variable "private_subnets" {
  type = map(object({
    zone = string
    cidr = string
  }))
  default = {
    "private-a" = {
      zone = "ru-central1-a"
      cidr = "192.168.20.0/24"
    }
    "private-d" = {
      zone = "ru-central1-d"
      cidr = "192.168.21.0/24"
    }
  }
  description = "Private subnets across 2 availability zones for MySQL"
}

# --- KMS ---
variable "kms_key_name" {
  type        = string
  default     = "k8s-kms-key"
  description = "Name of symmetric KMS key for Kubernetes secrets encryption"
}

variable "kms_key_algorithm" {
  type        = string
  default     = "AES_256"
  description = "KMS key encryption algorithm"
}

variable "kms_rotation_period" {
  type        = string
  default     = "8760h"
  description = "KMS key rotation period"
}

# --- MySQL ---
variable "mysql_cluster_name" {
  type        = string
  default     = "netology-mysql"
  description = "Managed MySQL cluster name"
}

variable "mysql_environment" {
  type        = string
  default     = "PRESTABLE"
  description = "Deployment environment (PRESTABLE or PRODUCTION)"
}

variable "mysql_version" {
  type        = string
  default     = "8.0"
  description = "MySQL version"
}

variable "mysql_resource_preset_id" {
  type        = string
  default     = "b2.medium"
  description = "MySQL host preset (fallback to s2.micro if burstable presets are disabled)"
}

variable "mysql_disk_type" {
  type        = string
  default     = "network-ssd"
  description = "MySQL disk type"
}

variable "mysql_disk_size" {
  type        = number
  default     = 20
  description = "MySQL disk size in GB"
}

variable "mysql_backup_hour" {
  type        = number
  default     = 23
  description = "Backup window start hour (UTC)"
}

variable "mysql_backup_minute" {
  type        = number
  default     = 59
  description = "Backup window start minute (UTC)"
}

variable "mysql_deletion_protection" {
  type        = bool
  default     = true
  description = "Protect MySQL cluster from accidental deletion"
}

variable "mysql_db_name" {
  type        = string
  default     = "netology_db"
  description = "Database name"
}

variable "mysql_user" {
  type        = string
  description = "Database user login"
}

variable "mysql_password" {
  type        = string
  sensitive   = true
  description = "Database user password"
}

variable "mysql_auth_plugin" {
  type        = string
  default     = "MYSQL_NATIVE_PASSWORD"
  description = "Default authentication plugin for MySQL 8.0 compatibility"
}

# --- Kubernetes ---
variable "k8s_sa_name" {
  type        = string
  default     = "k8s-sa"
  description = "Service account name for Managed Kubernetes"
}

variable "k8s_cluster_name" {
  type        = string
  default     = "netology-k8s"
  description = "Managed Kubernetes cluster name"
}

variable "k8s_version" {
  type        = string
  default     = "1.33"
  description = "Kubernetes master and node group version"
}

variable "k8s_release_channel" {
  type        = string
  default     = "STABLE"
  description = "Kubernetes release channel"
}

variable "k8s_cluster_ipv4_range" {
  type        = string
  default     = "10.112.0.0/16"
  description = "CIDR block for Kubernetes pods"
}

variable "k8s_service_ipv4_range" {
  type        = string
  default     = "10.96.0.0/16"
  description = "CIDR block for Kubernetes services"
}

variable "k8s_node_group_name" {
  type        = string
  default     = "netology-workers"
  description = "Node group name"
}

variable "k8s_node_subnet_key" {
  type        = string
  default     = "public-d"
  description = "Key from public_subnets for autoscaling node group"
}

variable "k8s_node_platform_id" {
  type        = string
  default     = "standard-v3"
  description = "Compute platform for worker nodes"
}

variable "k8s_node_cores" {
  type        = number
  default     = 2
  description = "vCPU count per worker node"
}

variable "k8s_node_core_fraction" {
  type        = number
  default     = 20
  description = "Baseline CPU fraction (%) per worker node"
}

variable "k8s_node_memory" {
  type        = number
  default     = 2
  description = "RAM in GB per worker node"
}

variable "k8s_node_disk_type" {
  type        = string
  default     = "network-hdd"
  description = "Boot disk type for worker nodes"
}

variable "k8s_node_disk_size" {
  type        = number
  default     = 64
  description = "Boot disk size in GB for worker nodes"
}

variable "k8s_node_preemptible" {
  type        = bool
  default     = true
  description = "Use preemptible VMs for worker nodes"
}

variable "k8s_node_min" {
  type        = number
  default     = 3
  description = "Minimum worker nodes in autoscaling group"
}

variable "k8s_node_initial" {
  type        = number
  default     = 3
  description = "Initial worker nodes in autoscaling group"
}

variable "k8s_node_max" {
  type        = number
  default     = 6
  description = "Maximum worker nodes in autoscaling group"
}