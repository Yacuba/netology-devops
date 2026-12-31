# Домашнее задание к занятию «Кластеры. Ресурсы под управлением облачных провайдеров»

## Задание 1. Yandex Cloud

Инфраструктура развернута через Terraform в Yandex Cloud.

### Структура конфигурации

Код разделен на модульные файлы.

- [`src/YC/providers.tf`](./src/YC/providers.tf) - объявление провайдера и авторизация по файлу ключа сервисного аккаунта.
- [`src/YC/variables.tf`](./src/YC/variables.tf) - входные переменные сети, KMS, MySQL и Kubernetes. Пароль БД помечен флагом `sensitive = true`.
- [`src/YC/iam.tf`](./src/YC/iam.tf) - сервисный аккаунт `k8s-sa` и точечная выдача ролей через `yandex_resourcemanager_folder_iam_member` (`k8s.clusters.agent`, `vpc.publicAdmin`, `load-balancer.admin`, `container-registry.images.puller`).
- [`src/YC/kms.tf`](./src/YC/kms.tf) - симметричный ключ `k8s-kms-key` (`AES_256`, ротация `8760h`) и право `kms.keys.encrypterDecrypter` для `k8s-sa`.
- [`src/YC/network.tf`](./src/YC/network.tf) - сеть `netology-vpc`, три public-подсети (`a`, `d`, `e`), две private-подсети (`a`, `d`) и security group `mysql-private-sg` (входящий TCP `3306` только из public-подсетей и CIDR подов `10.112.0.0/16`).
- [`src/YC/mysql.tf`](./src/YC/mysql.tf) - отказоустойчивый кластер MySQL `8.0` (`PRESTABLE`, `b2.medium`, `20 GB network-ssd`, бэкап `23:59`, `maintenance_window = ANYTIME`, `deletion_protection = true`), база `netology_db` и пользователь.
- [`src/YC/k8s.tf`](./src/YC/k8s.tf) - региональный мастер Managed Kubernetes `1.33` (`STABLE`, `CALICO`, `kms_provider`) в трех public-подсетях и группа узлов `netology-workers` с автомасштабированием от `3` до `6` машин в `ru-central1-d`.
- [`src/YC/outputs.tf`](./src/YC/outputs.tf) - идентификаторы созданных ресурсов, `mysql_rw_fqdn` и внешний endpoint мастера.
- [`src/YC/terraform.tfvars.example`](./src/YC/terraform.tfvars.example) - шаблон файла переменных.
- [`src/YC/k8s/phpmyadmin-deployment.yaml`](./src/YC/k8s/phpmyadmin-deployment.yaml) и [`src/YC/k8s/phpmyadmin-service.yaml`](./src/YC/k8s/phpmyadmin-service.yaml) - манифесты phpMyAdmin и сервиса типа `LoadBalancer`.

### Развертывание инфраструктуры

Инициализация и применение конфигурации выполнены из каталога `src/YC/`:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Команда `terraform apply` создала 19 ресурсов. В выводе `Outputs` получены ID ключа KMS `abjr8mca8n455bp6cu2c`, кластера MySQL `c9qo61ia2kjar5diiqh8` с двумя хостами в `ru-central1-a` и `ru-central1-d`, регионального кластера Kubernetes `catmgdk4d0trlovo023n` и группы узлов `catfptfegin0irosif3j`.

<img width="465" height="365" alt="task_1_screenshot_1" src="https://github.com/user-attachments/assets/e9fde226-336a-406a-987b-6639174796be" />

### Проверка кластера MySQL, KMS и Kubernetes

Параметры MySQL, список хостов, база данных и состояние кластера Kubernetes проверены через `yc` CLI:

```bash
yc managed-mysql cluster get --id c9qo61ia2kjar5diiqh8 | grep -E -A 2 "environment:|health:|status:|deletion_protection:|resource_preset_id:|disk_size:|backup_window_start:|maintenance_window:"
yc managed-mysql hosts list --cluster-id c9qo61ia2kjar5diiqh8
yc managed-mysql database list --cluster-id c9qo61ia2kjar5diiqh8
yc kms symmetric-key get --id abjr8mca8n455bp6cu2c | grep -E "id:|name:|status:|default_algorithm:|rotation_period:"
yc managed-kubernetes cluster list
yc managed-kubernetes node-group list
```

Кластер MySQL запущен в окружении `PRESTABLE` на пресете `b2.medium` с диском `20 GB` (`21474836480` байт, `network-ssd`). Резервное копирование назначено на `23:59`, окно обслуживания выставлено в `anytime`, защита от удаления включена (`deletion_protection: true`).

<img width="904" height="348" alt="task_1_screenshot_2" src="https://github.com/user-attachments/assets/54e923dd-d07b-42e8-9425-e523b682f2c9" />

Оба хоста БД работают без публичных адресов в разных зонах доступности (`MASTER` в `ru-central1-a`, `REPLICA` в `ru-central1-d`). В кластере создана база `netology_db`.

<img width="1179" height="240" alt="task_1_screenshot_3" src="https://github.com/user-attachments/assets/9c97166e-17ee-49e2-868f-877add45d63c" />

Ключ `k8s-kms-key` находится в статусе `ACTIVE` (`AES_256`, период ротации `31536000s`). Региональный кластер `netology-k8s` и группа узлов `netology-workers` перешли в `HEALTHY` / `RUNNING`.

<img width="923" height="425" alt="task_1_screenshot_4" src="https://github.com/user-attachments/assets/69ef2456-4c6a-4a33-a068-591cf2207e2c" />

### Подключение к кластеру через kubectl

Конфигурация доступа загружена стандартной командой `yc`:

```bash
yc managed-kubernetes cluster get-credentials --id catmgdk4d0trlovo023n --external --force
kubectl get nodes -o wide
kubectl get pods -n kube-system
```

Все три воркер-ноды в статусе `Ready` (`v1.33.3`, `containerd://2.2.1`, зона `ru-central1-d`). Системные поды `calico`, `coredns`, `kube-proxy`, `metrics-server`, `ip-masq-agent`, `npd` и `yc-disk-csi-node` запущены в статусе `Running`.

<img width="1113" height="537" alt="task_1_screenshot_5" src="https://github.com/user-attachments/assets/3ef9cb45-658f-4fa3-affd-f6b10e0ff93e" />

### Развертывание phpMyAdmin и сервиса LoadBalancer

Адрес мастера MySQL передан в `ConfigMap` напрямую из `terraform output`:

```bash
MYSQL_HOST=$(terraform output -raw mysql_rw_fqdn)
kubectl create configmap phpmyadmin-config \
  --from-literal=PMA_HOST="$MYSQL_HOST" \
  --from-literal=PMA_PORT="3306" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f ./k8s/
kubectl rollout status deployment/phpmyadmin
kubectl get pods,svc -l app=phpmyadmin -o wide
```

Под `phpmyadmin-657f494f68-jx8g8` работает на ноде `cl114npsh419qao1dd6g-atim` (`10.112.2.4`). Сервис `phpmyadmin-lb` типа `LoadBalancer` получил публичный IP `51.250.5.225` и пробрасывает порт `80` на `NodePort 31175`.

<img width="1044" height="109" alt="task_1_screenshot_6" src="https://github.com/user-attachments/assets/97067815-d0ab-48b6-99ab-89e35d5c8999" />

В браузере по адресу `http://51.250.5.225` открылся интерфейс phpMyAdmin. После входа отображаются подключение к серверу `c-c9qo61ia2kjar5diiqh8.rw.mdb.yandexcloud.net:3306` и база данных `netology_db`.

<img width="835" height="451" alt="task_1_screenshot_7" src="https://github.com/user-attachments/assets/0f91bec2-868d-481c-b7fa-665d9892ea1c" />
