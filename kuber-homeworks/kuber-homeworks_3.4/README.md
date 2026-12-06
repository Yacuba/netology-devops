# Домашнее задание к занятию «Обновление приложений»

### Задание 1. Выбрать стратегию обновления приложения и описать ваш выбор

Для заданных условий выбрана стратегия обновления **Recreate**. 

Обоснование выбора:
- **Несовместимость версий.** Ключевое условие - новая версия приложения не умеет работать со старой. Стратегии `RollingUpdate` и `Canary` исключаются. Они предполагают одновременную работу старых и новых реплик, что неизбежно приведет к сбоям логики и ошибкам пользователей при балансировке запросов.
- **Ограниченность ресурсов.** Запас мощностей составляет всего 20% в период минимальной нагрузки. Стратегия `Blue-Green` требует наличия 100% свободных ресурсов для одновременного запуска второго независимого контура. Реализовать ее на текущей инфраструктуре невозможно.
- **Оптимальный сценарий.** Стратегия `Recreate` сначала полностью удаляет старые поды, высвобождая ресурсы, после чего разворачивает поды новой версии. Возникающий простой (downtime) нивелируется проведением релиза в регламентное окно обслуживания при минимальной нагрузке на систему.

### Задание 2. Обновить приложение

1. Подготовлен манифест Deployment на 5 реплик с двумя контейнерами в поде: `nginx:1.19` и сетевой утилитой `wbitt/network-multitool`. Для исключения конфликта портов переменным окружения `HTTP_PORT` и `HTTPS_PORT` назначены порты `8080` и `11443`. Для быстрого обновления без простоя задана стратегия `RollingUpdate` с параметрами `maxSurge: 100%` и `maxUnavailable: 0`. Конфигурация вынесена в файл [task_2/deployment.yaml](task_2/deployment.yaml).
2. Манифест применен в кластере. Запуск всех 5 подов проверен командами вывода статуса и версий контейнеров:

```bash
kubectl apply -f task_2/deployment.yaml &&
kubectl rollout status deployment netology-app &&
kubectl get pods -l app=netology-app -o wide &&
kubectl get deployment netology-app -o jsonpath='{range .spec.template.spec.containers[*]}{.name}{": "}{.image}{"\n"}{end}'
```

![Развертывание 5 реплик приложения с nginx 1.19 и multitool](task_2_screenshot_1)

3. Выполнено обновление версии веб-сервера до `nginx:1.20`. Благодаря `maxSurge: 100%` контроллер моментально запустил новую группу подов, а `maxUnavailable: 0` исключил деградацию емкости сервиса:

```bash
kubectl set image deployment/netology-app nginx=nginx:1.20 &&
kubectl rollout status deployment netology-app &&
kubectl get pods -l app=netology-app -o wide &&
kubectl get deployment netology-app -o jsonpath='{range .spec.template.spec.containers[*]}{.name}{": "}{.image}{"\n"}{end}'
```

![Быстрое обновление приложения до nginx 1.20](task_2_screenshot_2)

4. Проведена попытка обновления образа nginx на заведомо несуществующую версию `nginx:1.50`. Процесс выкатки прерван по таймауту. Новые реплики перешли в состояние `ImagePullBackOff` и `ErrImagePull`. При этом все 5 подов рабочей версии `nginx:1.20` продолжили работу без потери доступности сервиса:

```bash
kubectl set image deployment/netology-app nginx=nginx:1.50 &&
kubectl rollout status deployment netology-app --timeout=30s ||
kubectl get pods -l app=netology-app -o wide
```

![Попытка обновления на несуществующий образ nginx 1.50 и сохранение доступности](task_2_screenshot_3)

5. Выполнен откат к предыдущей стабильной версии через механизм `rollout undo`. Неисправные поды удалены, приложение вернулось в согласованное состояние с версией `nginx:1.20`:

```bash
kubectl rollout undo deployment netology-app &&
kubectl rollout status deployment netology-app &&
kubectl get pods -l app=netology-app -o wide &&
kubectl get deployment netology-app -o jsonpath='{range .spec.template.spec.containers[*]}{.name}{": "}{.image}{"\n"}{end}'
```

![Откат Deployment к стабильной версии после сбоя](task_2_screenshot_4)

### Задание 3*. Создать Canary deployment

1. Для формирования двух разных версий веб-страниц созданы два ConfigMap: `cm-app-v1` и `cm-app-v2`. Конфигурация вынесена в файл [task_3/configmaps.yaml](task_3/configmaps.yaml).
2. Подготовлены два независимых Deployment (`app-v1` и `app-v2`) на базе образа `nginx:1.20`. Каждый Deployment монтирует соответствующий ConfigMap в каталог веб-сервера `/usr/share/nginx/html`. Манифест расположен в файле [task_3/deployments.yaml](task_3/deployments.yaml).
3. Для сетевого взаимодействия описаны два Service (`app-v1-svc` и `app-v2-svc`), распределяющие запросы по селекторам подов. Файл конфигурации: [task_3/services.yaml](task_3/services.yaml).
4. В кластере используется Ingress-контроллер Traefik. Канареечная маршрутизация настроена через нативный ресурс `IngressRoute` с весовым разделением трафика между сервисами в пропорции 50/50. Конфигурация описана в файле [task_3/ingress.yaml](task_3/ingress.yaml).
5. Все ресурсы развернуты в кластере. Корректность запуска подов, сервисов и правила маршрутизации проверена выводом статуса:

```bash
kubectl get cm,deploy,svc,ingressroute
```

![Развернутые объекты Canary deployment](task_3_screenshot_1)

6. Проведено тестирование балансировки трафика. Серия HTTP-запросов с заголовком хоста `canary.local` направлена на внешний адрес узла кластера. Контроллер распределил нагрузку строго поровну между `App Version 1` и `App Version 2`:

```bash
for i in {1..2}; do curl -s -H "Host: canary.local" http://153.51.176.254/; echo; done && echo "---" && \
for i in {1..50}; do curl -s -H "Host: canary.local" http://153.51.176.254/ | grep -o "App Version [12]"; done | sort | uniq -c
```

![Тестирование канареечной балансировки трафика 50 на 50](task_3_screenshot_2)