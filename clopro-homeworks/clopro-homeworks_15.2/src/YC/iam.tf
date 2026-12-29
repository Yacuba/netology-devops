resource "yandex_iam_service_account" "storage_sa" {
  name        = "storage-sa"
  description = "Service account for Object Storage management"
}

resource "yandex_resourcemanager_folder_iam_member" "storage_admin" {
  folder_id = var.folder_id
  role      = "storage.admin"
  member    = "serviceAccount:${yandex_iam_service_account.storage_sa.id}"
}

resource "yandex_iam_service_account_static_access_key" "storage_sa_key" {
  service_account_id = yandex_iam_service_account.storage_sa.id
  description        = "Static access key for Object Storage"
  depends_on         = [yandex_resourcemanager_folder_iam_member.storage_admin]
}

resource "yandex_iam_service_account" "ig_sa" {
  name        = "instance-group-sa"
  description = "Service account for Compute Instance Group"
}

resource "yandex_resourcemanager_folder_iam_member" "ig_compute_editor" {
  folder_id = var.folder_id
  role      = "compute.editor"
  member    = "serviceAccount:${yandex_iam_service_account.ig_sa.id}"
}

resource "yandex_resourcemanager_folder_iam_member" "ig_lb_editor" {
  count     = var.enable_alb ? 0 : 1
  folder_id = var.folder_id
  role      = "load-balancer.editor"
  member    = "serviceAccount:${yandex_iam_service_account.ig_sa.id}"
}

resource "yandex_resourcemanager_folder_iam_member" "ig_vpc_public_admin" {
  folder_id = var.folder_id
  role      = "vpc.publicAdmin"
  member    = "serviceAccount:${yandex_iam_service_account.ig_sa.id}"
}

resource "yandex_resourcemanager_folder_iam_member" "ig_alb_editor" {
  count     = var.enable_alb ? 1 : 0
  folder_id = var.folder_id
  role      = "alb.editor"
  member    = "serviceAccount:${yandex_iam_service_account.ig_sa.id}"
}