resource "yandex_storage_bucket" "images" {
  access_key    = yandex_iam_service_account_static_access_key.storage_sa_key.access_key
  secret_key    = yandex_iam_service_account_static_access_key.storage_sa_key.secret_key
  bucket        = var.bucket_name
  force_destroy = true

  anonymous_access_flags {
    read        = true
    list        = false
    config_read = false
  }

  depends_on = [yandex_resourcemanager_folder_iam_member.storage_admin]
}

resource "yandex_storage_object" "picture" {
  access_key   = yandex_iam_service_account_static_access_key.storage_sa_key.access_key
  secret_key   = yandex_iam_service_account_static_access_key.storage_sa_key.secret_key
  bucket       = yandex_storage_bucket.images.bucket
  key          = var.image_file_name
  source       = var.image_file_path
  content_type = var.image_content_type
  acl          = "public-read"
}