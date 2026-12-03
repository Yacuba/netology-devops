# Домашнее задание к занятию «Как работает сеть в K8s»

### Задание 1. Создать сетевую политику или несколько политик для обеспечения доступа

1. В пространстве имен `app` развернуты три компонента приложения: `frontend`, `backend` и `cache`. Для каждого компонента создан Deployment на базе образа `wbitt/network-multitool` и соответствующий сервис ClusterIP на порту 80.
   - Манифест развертывания приложений: [00-apps.yaml](task_1/manifests/00-apps.yaml).

2. Запуск подов и сервисов проверен в кластере:

```bash
kubectl apply -f task_1/manifests/00-apps.yaml && \
kubectl get pods,svc -n app -o wide
```

![Развернутые поды и сервисы в namespace app](task_1_screenshot_1)

3. До применения ограничений проверена базовая сетевая доступность. По умолчанию весь трафик внутри кластера открыт, поэтому запросы проходят по всем направлениям (включая нежелательный маршрут от `frontend` напрямую в `cache`):

```bash
kubectl exec -n app -c network-multitool deploy/frontend -- curl -s -m 3 http://backend && echo "frontend -> backend: OK" && \
kubectl exec -n app -c network-multitool deploy/frontend -- curl -s -m 3 http://cache && echo "frontend -> cache: OK" && \
kubectl exec -n app -c network-multitool deploy/backend -- curl -s -m 3 http://cache && echo "backend -> cache: OK"
```

![Проверка связности компонентов до применения NetworkPolicy](task_1_screenshot_2)

4. Для изоляции трафика подготовлен и применен манифест сетевых политик: [01-network-policy.yaml](task_1/manifests/01-network-policy.yaml).
   Логика правил:
   - `default-deny-ingress`: блокирует весь входящий трафик для всех подов неймспейса `app`.
   - `backend-ingress`: разрешает входящие TCP-соединения на 80 порт только от подов с меткой `app: frontend`.
   - `cache-ingress`: разрешает входящие TCP-соединения на 80 порт только от подов с меткой `app: backend`.
   - Исходящий трафик (Egress) оставлен открытым для беспрепятственного обращения к DNS-сервису кластера (CoreDNS).

5. Выполнено контрольное тестирование сетевого взаимодействия после применения политик. Разрешенные маршруты (`frontend -> backend` и `backend -> cache`) успешно возвращают HTTP 200, а любые нерегламентированные обращения (`frontend -> cache`, `cache -> backend`, `backend -> frontend`) сбрасываются по таймауту:

```bash
echo -n "frontend -> backend: " && kubectl exec -n app -c network-multitool deploy/frontend \
  -- curl -s -m 3 http://backend > /dev/null && echo "SUCCESS (200 OK)" || echo "FAILED" && \
echo -n "backend -> cache: " && kubectl exec -n app -c network-multitool deploy/backend \
  -- curl -s -m 3 http://cache > /dev/null && echo "SUCCESS (200 OK)" || echo "FAILED" && \
echo -n "frontend -> cache: " && kubectl exec -n app -c network-multitool deploy/frontend \
  -- curl -s -m 3 http://cache > /dev/null && echo "UNEXPECTED ACCESS" || echo "BLOCKED (Timeout)" && \
echo -n "cache -> backend: " && kubectl exec -n app -c network-multitool deploy/cache \
  -- curl -s -m 3 http://backend > /dev/null && echo "UNEXPECTED ACCESS" || echo "BLOCKED (Timeout)" && \
echo -n "backend -> frontend: " && kubectl exec -n app -c network-multitool deploy/backend \
  -- curl -s -m 3 http://frontend > /dev/null && echo "UNEXPECTED ACCESS" || echo "BLOCKED (Timeout)"
```

![Демонстрация работы NetworkPolicy: разрешенные и заблокированные маршруты](task_1_screenshot_3)