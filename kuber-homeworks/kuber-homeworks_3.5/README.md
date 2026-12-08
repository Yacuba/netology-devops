# Домашнее задание к занятию «Troubleshooting»

### Задание. Устранить неисправности при деплое приложения web-consumer

#### 1. Выявление проблем

Перед запуском манифеста в кластере созданы требуемые пространства имен `web` и `data`. 

После применения исходного манифеста приложение `web-consumer` не перешло в рабочее состояние:

```bash
kubectl apply -f files/task.yaml &&
kubectl get pods -n web && kubectl get pods -n data
```

![Статус подов после первичного деплоя](task_1_screenshot_1)

Поды консьюмера зависли со статусами `ErrImagePull` и `ImagePullBackOff`. Проверка журнала событий пространства имен `web` выявила причину сбоя рантайма containerd:

```bash
kubectl get events -n web | grep failed
```

![События кластера с ошибкой загрузки устаревшего манифеста образа](task_1_screenshot_2)

**Проблема 1 - устаревший образ:** В манифесте указан образ `radial/busyboxplus:curl`. Он собран по устаревшей спецификации Docker Image Manifest v2, Schema 1. Рантайм containerd версии 2.0+ больше не поддерживает данную схему манифестов, из-за чего контейнер не может загрузиться и распаковаться на рабочих нодах.

Для перехода к сетевой диагностике образ контейнера заменен на актуальный `curlimages/curl:8.5.0`. После перезапуска поды перешли в статус `Running`, однако в логах зафиксирован сетевой сбой:

```bash
kubectl rollout status deployment/web-consumer -n web &&
kubectl get pods -n web && kubectl get pods -n data &&
kubectl logs -n web deployment/web-consumer --tail=5
```

![Ошибка разрешения доменного имени в логах web-consumer](task_1_screenshot_3)

**Проблема 2 - сетевая маршрутизация DNS:** В контейнере выполняется вызов `curl auth-db`. Поды `web-consumer` запущены в пространстве имен `web`. Внутренний DNS-резолвер Kubernetes (CoreDNS) при передаче неквалифицированного имени пытается найти сервис в локальном неймспейсе (`auth-db.web.svc.cluster.local`). Сервис базы `auth-db` расположен в пространстве имен `data`. Короткое имя не резолвится, вызывая ошибку `curl: (6) Could not resolve host: auth-db`.

---

#### 2. Исправление манифеста

Для устранения выявленных сбоев скорректирован файл манифеста [files/task.yaml](files/task.yaml):
- Образ контейнера `web-consumer` заменен на рабочий `curlimages/curl:8.5.0`.
- В команде запуска curl короткое имя `auth-db` заменено на FQDN-маршрут с указанием целевого неймспейса: `auth-db.data`.

Итоговый блок развертывания `web-consumer`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web-consumer
  namespace: web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: web-consumer
  template:
    metadata:
      labels:
        app: web-consumer
    spec:
      containers:
      - command:
        - sh
        - -c
        - while true; do curl -s auth-db.data; sleep 5; done
        image: curlimages/curl:8.5.0
        name: busybox
```

---

#### 3. Подтверждение решения проблемы

Обновленная конфигурация применена в кластере:

```bash
kubectl apply -f files/task.yaml &&
kubectl rollout status deployment/web-consumer -n web &&
sleep 15 &&
kubectl logs -n web deployment/web-consumer --tail=15
```

![Вывод логов с ответом веб-сервера nginx](task_1_screenshot_4)

Поды получают доступ к сервису `auth-db` в соседнем неймспейсе, в журнале контейнера стабильно фиксируется HTML-ответ страницы Nginx.