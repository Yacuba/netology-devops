output "vpc_id" {
  description = "VPC network ID"
  value       = yandex_vpc_network.vpc.id
}

output "kms_key_id" {
  description = "KMS key ID used for Kubernetes secrets encryption"
  value       = yandex_kms_symmetric_key.k8s_key.id
}

output "mysql_cluster_id" {
  description = "Managed MySQL cluster ID"
  value       = yandex_mdb_mysql_cluster.mysql.id
}

output "mysql_hosts" {
  description = "MySQL cluster hosts (FQDN and zone)"
  value = [
    for h in yandex_mdb_mysql_cluster.mysql.host : {
      fqdn = h.fqdn
      zone = h.zone
    }
  ]
}

output "mysql_rw_fqdn" {
  description = "Special FQDN always pointing to the current MySQL master"
  value       = "c-${yandex_mdb_mysql_cluster.mysql.id}.rw.mdb.yandexcloud.net"
}

output "k8s_cluster_id" {
  description = "Managed Kubernetes cluster ID"
  value       = yandex_kubernetes_cluster.k8s.id
}

output "k8s_external_endpoint" {
  description = "External API endpoint of Kubernetes master"
  value       = yandex_kubernetes_cluster.k8s.master[0].external_v4_endpoint
}

output "k8s_node_group_id" {
  description = "Kubernetes node group ID"
  value       = yandex_kubernetes_node_group.workers.id
}