# Block 5 Lab — Bank L2: Camunda, Prometheus/Grafana, ELK, Jira/Confluence

Dec 6, 2026 · Dmytro Baranov

**Status:** `AI-generated · To verify`

Вакансия L2 Application Support в украинском банке. Block 1, 2 и 4 закрывают Kubernetes, Linux/Docker, Azure и разбор инцидентов. Block 5 добавляет то, чего в них нет: Camunda, Prometheus/Grafana, ELK, Jira/Confluence, on-call и банковский домен. Всего около 37 часов новой работы плюс 5,5 часа повторения.

## Покрытие требований

Полностью лабы не закрывают ни одно из 13 требований. Шесть не покрывала ни одна лаба: Camunda, Prometheus/Grafana, ELK, Jira/Confluence, on-call и банковский домен. Остальные семь закрыты частично.

| Требование вакансии | Что уже есть в лабах | Чего не хватало → где закрываем |
| --- | --- | --- |
| L2-поддержка приложений и ПО | Block 1 Part B (триаж подов), Block 2 Part E (Linux/Docker/Terraform), Block 4 Part D (инциденты .NET + Azure) | Нет BPM/Java-приложения → Part A, Part G |
| Hands-on Camunda | — | Всё → Part A, B, G; Camunda 8 для общего понимания |
| Grafana, Prometheus | — (в Block 2 мониторинг на Azure Monitor/KQL) | Всё → Part C |
| ELK Stack | — (в Block 2 и 4 логи в Log Analytics) | Всё → Part D |
| Анализ логов, ранние признаки проблем | Block 1 B, Block 2 D (KQL, алерты), Block 4 C5 | Алерты на очередь, латентность и долю ошибок раньше жалоб клиентов → Part C; корреляция по business key → Part D |
| Базовый SQL | Block 4 A2 (только пользователь в Azure SQL); SQL-практикум из плана CSMS | Запросы для расследования, диалект PostgreSQL/Oracle → Part B |
| Git, GitHub | Репозитории ops-katas, Azure Repos в Block 2 C | Git как инструмент расследования: log, blame, bisect, revert → Part E |
| Jira и Confluence | — | Всё → Part F |
| Changes, requests, alerts, incidents | Алерты в Block 2 D, разбор инцидентов в Block 1/2/4 | ITIL-процесс в тикет-системе: incident, service request, change → Part F |
| On-call по инцидентам | — | Всё → Part H (симуляция дежурства) |
| База знаний и документация | Постмортемы в Block 4 D; KB-статьи в плане полигона CSMS | Confluence: runbook, KB-статья, шаблон постмортема → Part F |
| Работа с аналитиками, архитекторами, dev, QA | — (косвенно опыт Sitecore) | Эскалация в L3 с шагами воспроизведения → Part F; истории для интервью → Part H |
| Банковские системы и процессы | — | Процесс платежа с AML в Part A; домен (СЭП, карты, сверки, финмониторинг) → Part H |

Из стека банка Kubernetes закрывает Block 1. Kafka в вакансии не требуется: она есть в плане полигона CSMS, к ней можно вернуться позже. Основной язык банка Java, поэтому чтение Java stack trace входит в Part D.

## План и часы

Общий объём 42,5 часа обязательной работы (37 новых + 5,5 повторения) и 2 часа опционально. При 3 часах в день это около 15 рабочих дней, то есть три недели.

| # | Что делаем | Источник | Часы | Неделя | Результат |
| --- | --- | --- | --- | --- | --- |
| 1 | Поднять среду: compose, BPMN, воркер, проверка сервисов | Block 5 · Среда | 2 | 1 | 8 контейнеров в статусе healthy/running |
| 2 | Camunda 7: процесс платежа, Cockpit, REST, инциденты, ретраи | Block 5 · Part A | 5 | 1 | Умеешь найти инцидент, понять причину и перезапустить шаг |
| 3 | SQL по таблицам движка | Block 5 · Part B | 3 | 1 | 7 своих запросов для расследования в репозитории |
| 4 | Prometheus и Grafana: дашборд и 5 алертов | Block 5 · Part C | 5 | 1 | Дашборд на 6 панелей, алерты срабатывают в учениях |
| 5 | ELK: доставка логов, KQL, Java stack trace | Block 5 · Part D | 5 | 2 | Сохранённые запросы в Kibana и дашборд ошибок |
| 6 | Git: найти коммит-виновник, revert, PR | Block 5 · Part E | 2 | 2 | PR с revert и описанием влияния |
| 7 | Jira Service Management и Confluence | Block 5 · Part F | 4 | 2 | Инцидент, эскалация в L3, change, KB-статья, постмортем |
| 8 | Учения: 9 сценариев сломай → почини → задокументируй | Block 5 · Part G | 6 | 2 | 9 тикетов и 3 постмортема |
| 9 | On-call симуляция, банковский домен, вопросы интервью | Block 5 · Part H | 5 | 3 | 2 смены дежурства, ответы на 12 вопросов вслух на английском |
| 10 | Повтор: K8s-триаж (4 сценария) | Block 1 · Part B | 2 | 3 | Без подсказок за 10 минут на сценарий |
| 11 | Повтор: инциденты Linux/Docker (диск, Traefik, Keycloak) | Block 2 · Part E | 2 | 3 | То же |
| 12 | Повтор: инциденты и постмортемы на .NET + Service Bus | Block 4 · Part D | 1,5 | 3 | Одна история для интервью про DLQ |
| 13 | Camunda 8: c8run, Operate, метрики (опционально) | Block 5 · Camunda 8 | 2 | 3 | Можешь сравнить C7 и C8 в ответе на интервью |

Если собеседование назначат раньше, сократи до 1, 2, 4, 5, 7 и 9: это 26 часов и все требования, на которых чаще всего проверяют. Block 3 (Asterisk) к этой вакансии не относится.

## Среда

Весь стенд поднимается одной командой `docker compose up -d --build` и занимает около 5 ГБ памяти. Что внутри: процесс перевода денег в Camunda 7 на PostgreSQL; Python-воркер выполняет шаги и отдаёт метрики в Prometheus и JSON-логи в ELK.

| Сервис | Порт | Вход | Зачем |
| --- | --- | --- | --- |
| camunda (Camunda 7.24 Run) | 8080 | http://localhost:8080/camunda/app/ · demo / demo | Cockpit, Tasklist, REST `/engine-rest` |
| postgres | 5432 | camunda / camunda | База движка, Part B |
| worker | 8000 | http://localhost:8000/metrics | Выполняет external tasks, метрики, логи |
| traffic (профиль) | — | — | Фоновые платежи для Part C, G, H |
| prometheus | 9090 | http://localhost:9090 | Метрики и алерты |
| postgres-exporter | 9187 (внутри сети) | — | Метрики PostgreSQL |
| grafana | 3000 | admin / admin | Дашборд |
| elasticsearch · kibana · filebeat | 9200 · 5601 | http://localhost:5601 | Логи |

Camunda 7 Community Edition получила последний релиз 7.24 в октябре 2025 года, дальше обновлений для CE нет, а Enterprise поддерживается до апреля 2030. Банки часто живут на 7 и планируют переход на 8, поэтому основа лабы — 7, а в конце есть знакомство с 8.

**Подготовка.** Docker Desktop: Settings → Resources → Memory не меньше 6 ГБ. Если Elasticsearch падает с `max virtual memory areas vm.max_map_count [65530] is too low`, выполни в PowerShell `wsl -d docker-desktop sysctl -w vm.max_map_count=262144` и перезапусти контейнер.

**Папки** (PowerShell, внутри своего `ops-katas`):

```powershell
mkdir raif-lab; cd raif-lab
mkdir bpmn, worker, prometheus, filebeat, flags, logs\worker, logs\camunda, grafana\provisioning\datasources
"logs/`nflags/*`n" | Out-File -Encoding ascii .gitignore
```

**`docker-compose.yml`:**

```yaml
name: raif-lab
services:
  postgres:
    image: postgres:16
    environment:
      POSTGRES_DB: camunda
      POSTGRES_USER: camunda
      POSTGRES_PASSWORD: camunda
    ports: ["5432:5432"]
    volumes: [pgdata:/var/lib/postgresql/data]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U camunda -d camunda"]
      interval: 5s
      retries: 20

  camunda:
    image: camunda/camunda-bpm-platform:run-7.24.0
    depends_on:
      postgres: {condition: service_healthy}
    environment:
      DB_DRIVER: org.postgresql.Driver
      DB_URL: jdbc:postgresql://postgres:5432/camunda
      DB_USERNAME: camunda
      DB_PASSWORD: camunda
      WAIT_FOR: postgres:5432
      LOGGING_FILE_NAME: /camunda/logs/camunda.log
    ports: ["8080:8080"]
    volumes: ["./logs/camunda:/camunda/logs"]
    restart: unless-stopped

  worker:
    build: ./worker
    depends_on: [camunda]
    environment:
      ENGINE_URL: http://camunda:8080/engine-rest
    ports: ["8000:8000"]
    volumes: ["./flags:/app/flags", "./logs/worker:/logs"]
    restart: unless-stopped

  traffic:
    build: ./worker
    profiles: [traffic]
    depends_on: [camunda]
    command: ["sh", "-c", "while true; do python load.py 5; sleep 30; done"]
    restart: unless-stopped

  postgres-exporter:
    image: prometheuscommunity/postgres-exporter:v0.16.0
    environment:
      DATA_SOURCE_NAME: postgresql://camunda:camunda@postgres:5432/camunda?sslmode=disable
    depends_on: [postgres]

  prometheus:
    image: prom/prometheus:v3.1.0
    command: ["--config.file=/etc/prometheus/prometheus.yml", "--web.enable-lifecycle"]
    volumes: ["./prometheus:/etc/prometheus"]
    ports: ["9090:9090"]

  grafana:
    image: grafana/grafana:11.4.0
    environment:
      GF_SECURITY_ADMIN_PASSWORD: admin
    volumes: ["./grafana/provisioning:/etc/grafana/provisioning"]
    ports: ["3000:3000"]

  elasticsearch:
    image: docker.elastic.co/elasticsearch/elasticsearch:8.17.0
    environment:
      discovery.type: single-node
      xpack.security.enabled: "false"
      ES_JAVA_OPTS: -Xms1g -Xmx1g
    volumes: [esdata:/usr/share/elasticsearch/data]
    ports: ["9200:9200"]

  kibana:
    image: docker.elastic.co/kibana/kibana:8.17.0
    environment:
      ELASTICSEARCH_HOSTS: http://elasticsearch:9200
    depends_on: [elasticsearch]
    ports: ["5601:5601"]

  filebeat:
    image: docker.elastic.co/beats/filebeat:8.17.0
    user: root
    command: ["filebeat", "-e", "--strict.perms=false"]
    volumes:
      - ./filebeat/filebeat.yml:/usr/share/filebeat/filebeat.yml:ro
      - ./logs:/logs:ro
    depends_on: [elasticsearch]

volumes:
  pgdata:
  esdata:
```

Security в Elasticsearch выключен намеренно: это локальный стенд. В банке ELK всегда с TLS и ролями, и на интервью стоит это сказать.

**`worker/requirements.txt`:**

```text
requests==2.32.3
prometheus-client==0.21.1
```

**`worker/Dockerfile`:**

```dockerfile
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
CMD ["python", "-u", "worker.py"]
```

**`worker/aml.py`** — оценка риска вынесена отдельно, она понадобится в Part E:

```python
def aml_score(counterparty: str, amount: int) -> int:
    """0..100; 70 and above sends the payment to manual compliance review."""
    if "Offshore" in counterparty:
        return 85
    return 10 + amount % 50
```

**`worker/worker.py`** — забирает задачи по трём топикам, пишет JSON-логи и метрики, раз в 15 с спрашивает у движка число инцидентов и очередь:

```python
import json, logging, os, threading, time
import requests
from prometheus_client import Counter, Gauge, Histogram, start_http_server
from aml import aml_score

ENGINE = os.getenv("ENGINE_URL", "http://camunda:8080/engine-rest")
WORKER_ID = os.getenv("WORKER_ID", "worker-1")
TOPICS = ["check-limits", "aml-check", "post-transaction"]

class JsonFormatter(logging.Formatter):
    def format(self, r):
        d = {"@timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(r.created)),
             "level": r.levelname, "message": r.getMessage()}
        d.update(getattr(r, "ctx", {}))
        return json.dumps(d, ensure_ascii=False)

log = logging.getLogger("worker")
log.setLevel(logging.INFO)
for h in (logging.FileHandler("/logs/worker.log"), logging.StreamHandler()):
    h.setFormatter(JsonFormatter())
    log.addHandler(h)

TASKS = Counter("worker_tasks_total", "External tasks handled", ["topic", "result"])
DURATION = Histogram("worker_task_duration_seconds", "Task handling time", ["topic"])
INCIDENTS = Gauge("camunda_open_incidents", "Open incidents in the engine", ["type"])
BACKLOG = Gauge("camunda_external_tasks_backlog", "Unlocked tasks waiting for a worker", ["topic"])

def flag(name):
    return os.path.exists(f"/app/flags/{name}")

def handle(task):
    v, topic = task["variables"], task["topicName"]
    amount = v["amount"]["value"]
    if topic == "check-limits":
        if amount > 1_000_000:
            raise ValueError(f"amount {amount} exceeds hard limit 1000000")
        return {"limitOk": {"value": True, "type": "Boolean"}}
    if topic == "aml-check":
        if flag("aml_slow"):
            time.sleep(4)
        cp = v.get("counterparty", {}).get("value", "")
        return {"amlScore": {"value": aml_score(cp, amount), "type": "Integer"}}
    if topic == "post-transaction":
        if flag("core_down"):
            raise ConnectionError("core banking timeout after 5000 ms")
        return {"postedAt": {"value": time.strftime("%Y-%m-%dT%H:%M:%S"), "type": "String"}}

def work():
    while True:
        try:
            r = requests.post(f"{ENGINE}/external-task/fetchAndLock", json={
                "workerId": WORKER_ID, "maxTasks": 5, "asyncResponseTimeout": 10000,
                "topics": [{"topicName": t, "lockDuration": 30000} for t in TOPICS]}, timeout=15)
            r.raise_for_status()
        except requests.RequestException as e:
            log.error("engine unreachable: %s", e)
            time.sleep(5)
            continue
        for task in r.json():
            ctx = {"topic": task["topicName"], "processInstanceId": task["processInstanceId"],
                   "businessKey": task.get("businessKey"), "taskId": task["id"]}
            start = time.time()
            try:
                out = handle(task)
                requests.post(f"{ENGINE}/external-task/{task['id']}/complete",
                              json={"workerId": WORKER_ID, "variables": out}, timeout=10).raise_for_status()
                TASKS.labels(task["topicName"], "ok").inc()
                log.info("task completed", extra={"ctx": ctx})
            except Exception as e:
                left = max((task["retries"] if task["retries"] is not None else 3) - 1, 0)
                requests.post(f"{ENGINE}/external-task/{task['id']}/failure", json={
                    "workerId": WORKER_ID, "errorMessage": str(e)[:500], "errorDetails": repr(e),
                    "retries": left, "retryTimeout": 10000}, timeout=10)
                TASKS.labels(task["topicName"], "error").inc()
                log.error("task failed: %s (retries left %d)", e, left, extra={"ctx": ctx})
            finally:
                DURATION.labels(task["topicName"]).observe(time.time() - start)

def poll_engine():
    while True:
        try:
            for t in ("failedJob", "failedExternalTask"):
                c = requests.get(f"{ENGINE}/incident/count", params={"incidentType": t}, timeout=5).json()["count"]
                INCIDENTS.labels(t).set(c)
            for t in TOPICS:
                c = requests.get(f"{ENGINE}/external-task/count", timeout=5, params={
                    "topicName": t, "notLocked": "true", "withRetriesLeft": "true"}).json()["count"]
                BACKLOG.labels(t).set(c)
        except Exception as e:
            log.warning("engine stats failed: %s", e)
        time.sleep(15)

if __name__ == "__main__":
    start_http_server(8000)
    threading.Thread(target=poll_engine, daemon=True).start()
    work()
```

**`worker/load.py`** — генератор платежей; запускается отдельным контейнером, поэтому работает даже при остановленном воркере:

```python
import argparse, random, uuid
import requests

p = argparse.ArgumentParser()
p.add_argument("n", type=int, nargs="?", default=20)
p.add_argument("--no-fee", action="store_true")
p.add_argument("--amount", type=int)
p.add_argument("--cp")
a = p.parse_args()

for _ in range(a.n):
    amount = a.amount or random.choice([500, 2400, 15000, 73000, 120000])
    cp = a.cp or random.choice(["Nova Agro LLC", "Kyiv Retail", "ACME Offshore Ltd"])
    bk = f"TX-{uuid.uuid4().hex[:8].upper()}"
    variables = {"amount": {"value": amount, "type": "Long"},
                 "counterparty": {"value": cp, "type": "String"}}
    if not a.no_fee:
        variables["feeRate"] = {"value": 0.005, "type": "Double"}
    r = requests.post("http://camunda:8080/engine-rest/process-definition/key/payment-transfer/start",
                      json={"businessKey": bk, "variables": variables}, timeout=10)
    print(bk, amount, cp, r.status_code)
```

**`prometheus/prometheus.yml`:**

```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s
rule_files: [alerts.yml]
scrape_configs:
  - job_name: payment-worker
    static_configs: [{targets: ["worker:8000"]}]
  - job_name: postgres
    static_configs: [{targets: ["postgres-exporter:9187"]}]
  - job_name: prometheus
    static_configs: [{targets: ["localhost:9090"]}]
```

**`prometheus/alerts.yml`** (разбор в Part C):

```yaml
groups:
  - name: payments
    rules:
      - alert: WorkerDown
        expr: up{job="payment-worker"} == 0
        for: 1m
        labels: {severity: critical}
        annotations: {summary: "Payment worker is not scraped"}
      - alert: CamundaIncidentsOpen
        expr: sum(camunda_open_incidents) > 0
        for: 2m
        labels: {severity: warning}
        annotations: {summary: "{{ $value }} open incidents in Camunda"}
      - alert: ExternalTaskBacklogGrowing
        expr: sum by (topic) (camunda_external_tasks_backlog) > 20
        for: 3m
        labels: {severity: warning}
        annotations: {summary: "Backlog on {{ $labels.topic }}: {{ $value }} tasks"}
      - alert: WorkerErrorRatioHigh
        expr: sum(rate(worker_tasks_total{result="error"}[5m])) / sum(rate(worker_tasks_total[5m])) > 0.1
        for: 5m
        labels: {severity: critical}
        annotations: {summary: "More than 10% of tasks fail"}
      - alert: AmlLatencyP95High
        expr: histogram_quantile(0.95, sum by (le) (rate(worker_task_duration_seconds_bucket{topic="aml-check"}[5m]))) > 3
        for: 5m
        labels: {severity: warning}
        annotations: {summary: "AML check p95 is {{ $value }}s"}
```

**`grafana/provisioning/datasources/ds.yml`:**

```yaml
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
```

**`filebeat/filebeat.yml`** — воркер пишет JSON, Camunda пишет текст с многострочными Java stack traces:

```yaml
filebeat.inputs:
  - type: filestream
    id: worker
    paths: ["/logs/worker/*.log"]
    parsers:
      - ndjson:
          target: ""
          overwrite_keys: true
          add_error_key: true
    fields: {service: payment-worker}
    fields_under_root: true
  - type: filestream
    id: camunda
    paths: ["/logs/camunda/*.log"]
    parsers:
      - multiline:
          type: pattern
          pattern: '^\d{4}-\d{2}-\d{2}'
          negate: true
          match: after
    fields: {service: camunda}
    fields_under_root: true

output.elasticsearch:
  hosts: ["http://elasticsearch:9200"]
  index: "payments-%{+yyyy.MM.dd}"
setup.template.name: "payments"
setup.template.pattern: "payments-*"
setup.ilm.enabled: false
```

**Запуск и проверка:**

```powershell
docker compose up -d --build
docker compose ps
curl.exe -s http://localhost:8080/engine-rest/engine
```

Ожидаемо: все сервисы `running`, postgres `healthy`, движок отвечает `[{"name":"default"}]`. Camunda стартует 30–60 секунд; пока она не готова, воркер пишет `engine unreachable` — это нормально. На http://localhost:9090/targets все три цели `UP`. Если Camunda не может писать в `logs/camunda` (бывает на Linux), выполни `chmod 777 logs/camunda`.

## Part A — Camunda 7: процесс платежа, Cockpit, REST

К концу части ты проводишь платёж через все шаги, видишь три типа инцидентов и для каждого знаешь правильное действие L2: перезапустить, исправить данные или эскалировать.

**Процесс.** Перевод проходит пять шагов. *Calculate fee* — выражение, выполняемое движком асинхронно (job). *Check limits*, *AML screening* и *Post to core banking* — external tasks, их забирает воркер. Если AML-скор 70 и выше, платёж уходит на ручную проверку комплаенсу (user task).

### A1. BPMN

Сохрани как `bpmn/payment-transfer.bpmn`. Диаграмму (секция `BPMNDiagram`) можно открыть и поправить в бесплатном Camunda Modeler.

```xml
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xmlns:camunda="http://camunda.org/schema/1.0/bpmn"
  id="Definitions_payment" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="payment-transfer" name="Payment transfer" isExecutable="true" camunda:historyTimeToLive="P30D">
    <bpmn:startEvent id="Start" name="Transfer requested">
      <bpmn:outgoing>f1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:serviceTask id="CalcFee" name="Calculate fee" camunda:asyncBefore="true"
        camunda:expression="${execution.setVariable('fee', amount * feeRate)}">
      <bpmn:incoming>f1</bpmn:incoming>
      <bpmn:outgoing>f2</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:serviceTask id="CheckLimits" name="Check limits" camunda:type="external" camunda:topic="check-limits">
      <bpmn:incoming>f2</bpmn:incoming>
      <bpmn:outgoing>f3</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:serviceTask id="AmlCheck" name="AML screening" camunda:type="external" camunda:topic="aml-check">
      <bpmn:incoming>f3</bpmn:incoming>
      <bpmn:outgoing>f4</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:exclusiveGateway id="NeedReview" name="Manual review?">
      <bpmn:incoming>f4</bpmn:incoming>
      <bpmn:outgoing>f5</bpmn:outgoing>
      <bpmn:outgoing>f6</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:userTask id="ManualReview" name="Manual review" camunda:assignee="demo">
      <bpmn:incoming>f6</bpmn:incoming>
      <bpmn:outgoing>f7</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:serviceTask id="PostTx" name="Post to core banking" camunda:type="external" camunda:topic="post-transaction">
      <bpmn:incoming>f5</bpmn:incoming>
      <bpmn:incoming>f7</bpmn:incoming>
      <bpmn:outgoing>f8</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:endEvent id="End" name="Transfer posted">
      <bpmn:incoming>f8</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="f1" sourceRef="Start" targetRef="CalcFee" />
    <bpmn:sequenceFlow id="f2" sourceRef="CalcFee" targetRef="CheckLimits" />
    <bpmn:sequenceFlow id="f3" sourceRef="CheckLimits" targetRef="AmlCheck" />
    <bpmn:sequenceFlow id="f4" sourceRef="AmlCheck" targetRef="NeedReview" />
    <bpmn:sequenceFlow id="f5" name="score &lt; 70" sourceRef="NeedReview" targetRef="PostTx">
      <bpmn:conditionExpression xsi:type="bpmn:tFormalExpression">${amlScore &lt; 70}</bpmn:conditionExpression>
    </bpmn:sequenceFlow>
    <bpmn:sequenceFlow id="f6" name="score &gt;= 70" sourceRef="NeedReview" targetRef="ManualReview">
      <bpmn:conditionExpression xsi:type="bpmn:tFormalExpression">${amlScore &gt;= 70}</bpmn:conditionExpression>
    </bpmn:sequenceFlow>
    <bpmn:sequenceFlow id="f7" sourceRef="ManualReview" targetRef="PostTx" />
    <bpmn:sequenceFlow id="f8" sourceRef="PostTx" targetRef="End" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diagram_payment">
    <bpmndi:BPMNPlane id="Plane_payment" bpmnElement="payment-transfer">
      <bpmndi:BPMNShape id="Start_di" bpmnElement="Start"><dc:Bounds x="152" y="102" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="CalcFee_di" bpmnElement="CalcFee"><dc:Bounds x="240" y="80" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="CheckLimits_di" bpmnElement="CheckLimits"><dc:Bounds x="390" y="80" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="AmlCheck_di" bpmnElement="AmlCheck"><dc:Bounds x="540" y="80" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="NeedReview_di" bpmnElement="NeedReview" isMarkerVisible="true"><dc:Bounds x="695" y="95" width="50" height="50" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="ManualReview_di" bpmnElement="ManualReview"><dc:Bounds x="800" y="200" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="PostTx_di" bpmnElement="PostTx"><dc:Bounds x="950" y="80" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_di" bpmnElement="End"><dc:Bounds x="1102" y="102" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="f1_di" bpmnElement="f1"><di:waypoint x="188" y="120" /><di:waypoint x="240" y="120" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="f2_di" bpmnElement="f2"><di:waypoint x="340" y="120" /><di:waypoint x="390" y="120" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="f3_di" bpmnElement="f3"><di:waypoint x="490" y="120" /><di:waypoint x="540" y="120" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="f4_di" bpmnElement="f4"><di:waypoint x="640" y="120" /><di:waypoint x="695" y="120" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="f5_di" bpmnElement="f5"><di:waypoint x="745" y="120" /><di:waypoint x="950" y="120" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="f6_di" bpmnElement="f6"><di:waypoint x="720" y="145" /><di:waypoint x="720" y="240" /><di:waypoint x="800" y="240" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="f7_di" bpmnElement="f7"><di:waypoint x="900" y="240" /><di:waypoint x="1000" y="240" /><di:waypoint x="1000" y="160" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="f8_di" bpmnElement="f8"><di:waypoint x="1050" y="120" /><di:waypoint x="1102" y="120" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
```

### A2. Деплой

```powershell
curl.exe -s -F "deployment-name=payment-transfer" -F "deploy-changed-only=true" -F "data=@bpmn/payment-transfer.bpmn" http://localhost:8080/engine-rest/deployment/create
```

В ответе есть `deployedProcessDefinitions` с ключом `payment-transfer:1:...`. В Cockpit (Processes) появится определение процесса с диаграммой. С `deploy-changed-only=true` повторный деплой того же файла не создаёт новую версию.

### A3. Счастливый путь

```powershell
docker compose run --rm --no-deps worker python load.py 1 --amount 15000 --cp "Kyiv Retail"
docker compose logs worker --tail 10
```

В логах воркера три строки `task completed` с одним `businessKey`. В Cockpit экземпляра уже нет: Cockpit Community показывает только **живые** экземпляры. Завершённый платёж ищи в истории:

```powershell
irm "http://localhost:8080/engine-rest/history/process-instance?processInstanceBusinessKey=TX-XXXXXXXX"
irm "http://localhost:8080/engine-rest/history/variable-instance?processInstanceId=<id из ответа выше>" | ft name, type, value
```

### A4. Ручная проверка комплаенса

```powershell
docker compose run --rm --no-deps worker python load.py 1 --amount 2400 --cp "ACME Offshore Ltd"
```

Экземпляр остановится на *Manual review*: в Cockpit жетон стоит на user task. Открой Tasklist (http://localhost:8080/camunda/app/tasklist), задача назначена на demo. Нажми **Complete**, и платёж пройдёт дальше. Это wait state: движок фиксирует транзакцию и ждёт человека. Как раз у таких шагов больше всего вопросов «почему платёж висит».

### A5. Три типа инцидентов

Инцидент в Camunda появляется, когда у шага кончились retries. Пока retries больше 0, движок или воркер повторяет сам, и в Cockpit ничего красного нет. Поэтому одних инцидентов для мониторинга мало (см. Part C).

**(a) failedExternalTask — внешняя система лежит.**

```powershell
New-Item -ItemType File flags\core_down
docker compose run --rm --no-deps worker python load.py 3
```

Через \~30 секунд (3 попытки с паузой 10 с) на *Post to core banking* появятся инциденты. В Cockpit: Processes → payment-transfer → красное число на шаге → вкладка **Incidents**: тип, сообщение `core banking timeout after 5000 ms`, время. Это техническая ошибка: данные верные, причина снаружи. Действие L2: убедиться, что core снова доступен, и вернуть retries **всем** таким задачам разом.

```powershell
Remove-Item flags\core_down
$body = @{ retries = 3; externalTaskQuery = @{ topicName = "post-transaction"; noRetriesLeft = $true } } | ConvertTo-Json
irm -Method Put -Uri http://localhost:8080/engine-rest/external-task/retries -ContentType "application/json" -Body $body
```

По одному это делается в Cockpit кнопкой **Increment number of retries** на инциденте. Добавь к инциденту аннотацию (иконка рядом с сообщением) с номером тикета: так коллега в следующей смене поймёт, кто и зачем трогал экземпляр.

**(b) failedJob — ошибка в данных.**

```powershell
docker compose run --rm --no-deps worker python load.py 2 --no-fee
```

*Calculate fee* падает: в выражении нет переменной `feeRate`. Это **job** движка, воркер тут ни при чём. Открой инцидент в Cockpit и кликни сообщение: увидишь Java stack trace с `PropertyNotFoundException: Cannot resolve identifier 'feeRate'`. Перезапуск без исправления данных снова упадёт. Сначала добавь переменную (Cockpit → экземпляр → Variables → **Add variable**: `feeRate`, Double, `0.005`), потом верни retries. То же через REST:

```powershell
$pi = "<processInstanceId>"
irm -Method Put -Uri "http://localhost:8080/engine-rest/process-instance/$pi/variables/feeRate" -ContentType "application/json" -Body '{"value":0.005,"type":"Double"}'
$job = (irm "http://localhost:8080/engine-rest/job?processInstanceId=$pi")[0].id
irm -Method Put -Uri "http://localhost:8080/engine-rest/job/$job/retries" -ContentType "application/json" -Body '{"retries":1}'
```

В банке правка данных в платеже руками почти всегда идёт через тикет с подтверждением (принцип четырёх глаз). На интервью сначала скажи это, потом объясняй, как это делается технически.

**(c) Бизнес-отказ, оформленный как техническая ошибка.**

```powershell
docker compose run --rm --no-deps worker python load.py 1 --amount 2000000
```

*Check limits* падает три раза и даёт инцидент. Retry бесполезен: сумма не изменится. Это дефект дизайна. Отказ по лимиту должен быть BPMN error с граничным событием, которое ведёт к ветке «Reject transfer», а не к инциденту. Действие L2: не перезапускать, оформить баг на команду (Part F), а экземпляр отменить по процедуре — Cockpit → **Cancel** с причиной или `DELETE /process-instance/{id}`.

### A6. REST-шпаргалка для L2

| Вопрос | Запрос |
| --- | --- |
| Движок жив? | `GET /engine-rest/engine` |
| Какая версия процесса активна? | `GET /process-definition?key=payment-transfer&latestVersion=true` |
| Найти платёж по business key | `GET /process-instance?businessKey=TX-...` |
| Где сейчас стоит экземпляр? | `GET /process-instance/{id}/activity-instances` |
| Переменные экземпляра | `GET /process-instance/{id}/variables` |
| Все инциденты данного типа | `GET /incident?incidentType=failedExternalTask` |
| External tasks без retries | `GET /external-task?noRetriesLeft=true` |
| Вернуть retries | `PUT /external-task/{id}/retries` · `PUT /job/{id}/retries` |
| Завершённые платежи | `GET /history/process-instance?processInstanceBusinessKey=TX-...` |
| Отменить экземпляр | `DELETE /process-instance/{id}` |

**Что спросят на интервью**

- External task против Java delegate: воркер отделён от движка, пишется на любом языке, масштабируется отдельно, а падение воркера не роняет движок.
- Wait states и async continuations: движок коммитит транзакцию на user task, receive task, таймере и `asyncBefore/asyncAfter`. Ошибка после последнего коммита откатывает экземпляр к нему.
- Job executor и retries: по умолчанию 3 попытки, цикл задаётся `camunda:failedJobRetryTimeCycle`, например `R5/PT5M`.
- `OptimisticLockingException` в логах: две транзакции меняли один экземпляр; движок повторит сам, обычно это не инцидент.
- `historyTimeToLive` и history cleanup: без них таблицы `ACT_HI_*` растут бесконечно; с 7.20 деплой без TTL по умолчанию отклоняется (это учение G6).

## Part B — SQL по таблицам движка

К концу части у тебя файл `sql/investigate.sql` с запросами, которые отвечают на вопросы L2 без Cockpit: что упало, что застряло, где медленно, кого задело. Это и есть «базовый SQL» из вакансии, только на реальной схеме.

**Подключение:**

```powershell
docker compose exec postgres psql -U camunda -d camunda
```

```sql
\dt act_*
```

Префиксы таблиц: `ACT_RE_*` — развёрнутые процессы, `ACT_RU_*` — то, что выполняется сейчас, `ACT_HI_*` — история, `ACT_GE_*` — общие данные (stack traces, файлы), `ACT_ID_*` — пользователи. Перед запросами запусти фон: `docker compose run --rm --no-deps worker python load.py 30`, плюс несколько платежей с `--no-fee` и `--cp "ACME Offshore Ltd"`.

**Главное правило: только SELECT.** Состояние движка меняют через REST или Cockpit. Прямой `UPDATE ACT_RU_*` обходит кэш и логику движка и может сломать экземпляр насовсем. На интервью это хороший признак зрелости.

**B1. Открытые инциденты с бизнес-ключом платежа:**

```sql
SELECT i.incident_type_, i.activity_id_, i.incident_timestamp_,
       e.business_key_, left(i.incident_msg_, 80) AS msg
FROM act_ru_incident i
JOIN act_ru_execution e ON e.id_ = i.proc_inst_id_
ORDER BY i.incident_timestamp_ DESC;
```

**B2. Очередь external tasks по топикам:**

```sql
SELECT topic_name_,
       count(*)                                     AS total,
       count(*) FILTER (WHERE lock_exp_time_ > now()) AS locked,
       count(*) FILTER (WHERE retries_ = 0)          AS no_retries
FROM act_ru_ext_task
GROUP BY topic_name_;
```

Много `total`, мало `locked` — задачи никто не забирает (воркер лежит или не подписан на топик). Много `no_retries` — это инциденты.

**B3. Упавшие jobs и их stack trace:**

```sql
SELECT j.id_, j.retries_, j.exception_msg_,
       left(convert_from(b.bytes_, 'UTF8'), 600) AS stacktrace
FROM act_ru_job j
LEFT JOIN act_ge_bytearray b ON b.id_ = j.exception_stack_id_
WHERE j.retries_ = 0;
```

**B4. Платежи, которые ждут человека, и сколько ждут:**

```sql
SELECT t.name_, t.assignee_, e.business_key_,
       date_trunc('second', now() - t.create_time_) AS waiting
FROM act_ru_task t
JOIN act_ru_execution e ON e.id_ = t.proc_inst_id_
ORDER BY t.create_time_;
```

**B5. Переменные платежа по business key:**

```sql
SELECT name_, type_, text_, long_, double_
FROM act_ru_variable
WHERE proc_inst_id_ = (SELECT proc_inst_id_ FROM act_ru_execution
                       WHERE business_key_ = 'TX-XXXXXXXX' LIMIT 1);
```

**B6. Самые медленные шаги по истории:**

```sql
SELECT act_id_, count(*) AS runs,
       round(avg(duration_) / 1000.0, 2) AS avg_s,
       round(max(duration_) / 1000.0, 2) AS max_s
FROM act_hi_actinst
WHERE proc_def_key_ = 'payment-transfer' AND end_time_ IS NOT NULL
GROUP BY act_id_
ORDER BY avg_s DESC;
```

*Manual review* будет на первом месте, и это нормально: там ждёт человек. Если наверху *AML screening*, значит тормозит воркер или внешний сервис (учение G3).

**B7. Пропускная способность по часам:**

```sql
SELECT date_trunc('hour', start_time_) AS hour,
       count(*)          AS started,
       count(end_time_)  AS finished,
       round(avg(duration_) / 1000.0, 1) AS avg_s
FROM act_hi_procinst
WHERE proc_def_key_ = 'payment-transfer'
GROUP BY 1 ORDER BY 1 DESC;
```

**B8. Оценка влияния: офшорные платежи, прошедшие без ручной проверки** (понадобится в Part E и G9):

```sql
SELECT p.business_key_, p.start_time_
FROM act_hi_procinst p
JOIN act_hi_varinst v ON v.proc_inst_id_ = p.id_
     AND v.name_ = 'counterparty' AND v.text_ LIKE '%Offshore%'
WHERE NOT EXISTS (SELECT 1 FROM act_hi_actinst a
                  WHERE a.proc_inst_id_ = p.id_ AND a.act_id_ = 'ManualReview')
  AND p.end_time_ IS NOT NULL;
```

Сейчас запрос должен вернуть 0 строк. После «плохого» коммита в Part E он покажет, сколько платежей ушло без контроля комплаенса. Именно эту цифру спрашивают первой.

**B9. Здоровье самой базы:**

```sql
-- что выполняется прямо сейчас и чего ждёт
SELECT pid, state, wait_event_type, date_trunc('second', now() - query_start) AS running, left(query, 70)
FROM pg_stat_activity WHERE state <> 'idle' ORDER BY running DESC NULLS LAST;

-- самые большие таблицы движка
SELECT relname, pg_size_pretty(pg_total_relation_size(relid)) AS size
FROM pg_statio_user_tables ORDER BY pg_total_relation_size(relid) DESC LIMIT 10;
```

На живой системе в топе почти всегда `act_hi_*` и `act_ge_bytearray`. Значит, history cleanup не настроен или не успевает.

**Те же запросы в Oracle** (основная БД многих банков, ты с ней работал): имена таблиц те же, только в верхнем регистре (`ACT_RU_INCIDENT`). `LIMIT 1` → `FETCH FIRST 1 ROWS ONLY`, `now()` → `SYSTIMESTAMP`. `count(*) FILTER (WHERE ...)` → `SUM(CASE WHEN ... THEN 1 ELSE 0 END)`. Stack trace из BLOB: `UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(bytes_, 2000, 1))`. Перепиши B2 и B3 под Oracle на бумаге: такие вопросы задают на собеседованиях.

## Part C — Prometheus и Grafana: ранние признаки

К концу части у тебя дашборд из 6 панелей и 5 алертов. Ты на опыте увидишь главное: самые опасные сбои не дают ни одного инцидента и ни одной ошибки. Это и есть «выявлять ранние признаки до того, как проблема случится» из вакансии.

### C1. Фоновая нагрузка

```powershell
docker compose --profile traffic up -d traffic
```

Каждые 30 секунд стартует 5 платежей. Платежи с офшорным контрагентом копятся в Tasklist; раз в день закрывай их пачкой или просто не обращай внимания. Остановить фон: `docker compose stop traffic`.

### C2. PromQL в Prometheus

Открой http://localhost:9090 → **Query** и выполни каждый запрос в режиме Graph.

| Вопрос | PromQL |
| --- | --- |
| Кто жив? | `up` |
| Сколько задач в секунду по топикам и результату | `sum by (topic, result) (rate(worker_tasks_total[5m]))` |
| Доля ошибок | `sum by (topic) (rate(worker_tasks_total{result="error"}[5m])) / sum by (topic) (rate(worker_tasks_total[5m]))` |
| p95 времени обработки | `histogram_quantile(0.95, sum by (le, topic) (rate(worker_task_duration_seconds_bucket[5m])))` |
| Открытые инциденты | `camunda_open_incidents` |
| Очередь без воркера | `camunda_external_tasks_backlog` |
| Соединения к PostgreSQL | `sum by (state) (pg_stat_activity_count{datname="camunda"})` |

Три типа метрик, которые надо уметь объяснить. **Counter** только растёт (`worker_tasks_total`), сам по себе бесполезен — смотрят на `rate()` или `increase()`. **Gauge** ходит вверх-вниз (`camunda_open_incidents`), смотрят значение как есть. **Histogram** — набор counter-ов по корзинам `_bucket{le=...}`, из них считают перцентили. Перцентиль приблизительный: точность зависит от границ корзин.

### C3. Дашборд в Grafana

Зайди на http://localhost:3000 (admin / admin), Dashboards → New → Add visualization, источник Prometheus. Собери панели сам — именно так научишься читать чужие дашборды в банке.

| Панель | Тип | Запрос и настройка |
| --- | --- | --- |
| Throughput | Time series | задачи/с по топикам, legend `{{topic}} {{result}}` |
| Error ratio | Stat | доля ошибок без `by`, unit Percent (0.0-1.0), пороги: жёлтый 0.01, красный 0.1 |
| p95 latency | Time series | p95 по топикам, unit seconds |
| Backlog | Time series | `camunda_external_tasks_backlog`, линия порога 20 |
| Open incidents | Stat | `sum(camunda_open_incidents)`, красный при больше 0 |
| DB connections | Time series | соединения по state |

Добавь переменную дашборда `topic` (Settings → Variables → Query: `label_values(worker_tasks_total, topic)`) и подставь `{topic=~"$topic"}` в запросы. Сохрани дашборд, экспортируй JSON (Share → Export) в `grafana/dashboards/payments.json` и закоммить.

### C4. Алерты

Правила лежат в `prometheus/alerts.yml` (раздел «Среда»), состояние видно на http://localhost:9090/alerts. Алерт проходит состояния inactive → pending → firing. `for` задаёт, сколько условие должно держаться, чтобы одиночный всплеск не будил дежурного ночью. После правки файла: `curl.exe -X POST http://localhost:9090/-/reload`.

| Алерт | Что ловит | Почему это ранний сигнал | Первое действие L2 |
| --- | --- | --- | --- |
| WorkerDown | Воркер не отвечает на scrape | Платежи молча копятся, инцидентов нет | `docker compose ps`, логи воркера, рестарт |
| CamundaIncidentsOpen | Шаги без retries | Сигнал скорее поздний: retries уже кончились | Cockpit → тип инцидента → Part A5 |
| ExternalTaskBacklogGrowing | Задачи ждут дольше обычного | Клиенты ещё не заметили задержку | Жив ли воркер, не тормозит ли внешний сервис |
| WorkerErrorRatioHigh | Больше 10% попыток падает | Ошибки идут до того, как кончатся retries | Логи в Kibana по `level: ERROR`, группировка по message |
| AmlLatencyP95High | AML-шаг дольше 3 с | Деградация без единой ошибки | Связаться с владельцем AML-сервиса, следить за backlog |

### C5. Эксперимент: сбои без инцидентов

1. `docker compose stop worker`. Через \~1 минуту WorkerDown переходит в firing. В Cockpit ни одного инцидента, при этом B2 в SQL показывает растущий `total`. Метрика backlog пропала вместе с воркером: в лабе её отдаёт сам воркер. Урок: мониторинг не должен жить внутри того, что он мониторит. В проде метрики движка снимает отдельный экспортер или само приложение с движком (Spring Boot Actuator).
2. `docker compose start worker`. Очередь разгребается; на Throughput виден всплеск, потом возврат к норме.
3. `New-Item -ItemType File flags\aml_slow`. Через 5–7 минут срабатывает AmlLatencyP95High. Ошибок 0, инцидентов 0, падает только пропускная способность. Убери флаг: `Remove-Item flags\aml_slow`.

Сделай скриншот дашборда в момент каждого сбоя: скриншоты пойдут в постмортемы в Part F.

**Что спросят на интервью**

- RED и USE. RED — Rate, Errors, Duration для сервисов. USE — Utilization, Saturation, Errors для ресурсов. Дашборд выше — это RED плюс насыщение очереди.
- Почему алерт на симптом (латентность, доля ошибок) лучше алерта на причину (CPU 80%): симптом задевает клиента, а высокий CPU — не всегда.
- Pull-модель Prometheus: он сам ходит за метриками, поэтому `up == 0` бесплатно даёт проверку доступности. Для коротких batch-задач есть Pushgateway.
- Высокая кардинальность: нельзя класть `businessKey` или ID клиента в лейблы, каждая комбинация — отдельный временной ряд. Такие детали живут в логах (Part D).
- `lockDuration` external task должен быть больше времени обработки пачки. Иначе блокировка истечёт и задачу может забрать другой воркер, то есть будет двойная обработка. Поэтому шаг проводки платежа обязан быть идемпотентным.

## Part D — ELK: логи, корреляция, Java stack traces

К концу части ты по одному business key собираешь в Kibana всю историю платежа и читаешь Java stack trace так же уверенно, как .NET. Метрики говорят, что что-то не так; логи говорят, что именно и с каким платежом.

### D1. Логи доходят до Elasticsearch

```powershell
docker compose logs filebeat --tail 20
curl.exe -s "http://localhost:9200/_cat/indices/*payments*?v"
```

Должен появиться индекс с `payments` в имени (Filebeat 8 создаёт data stream, поэтому реальный индекс называется `.ds-payments-...`). Если индекса нет: в логах Filebeat ищи `Connection refused` (Elasticsearch ещё стартует) или `no such file` (не те пути в `filebeat.yml`).

### D2. Data view и Discover

Kibana (http://localhost:5601) → Stack Management → **Data Views** → Create: имя `payments`, index pattern `payments-*`, timestamp `@timestamp`. Затем Discover, интервал Last 1 hour. Добавь колонки `service`, `level`, `topic`, `businessKey`, `message`.

### D3. KQL-запросы

| Задача | KQL |
| --- | --- |
| Все ошибки воркера | `service : "payment-worker" and level : "ERROR"` |
| История одного платежа | `businessKey : "TX-XXXXXXXX"` |
| Таймауты core banking | `service : "payment-worker" and message : "core banking timeout"` |
| Проблемы на шаге проводки, кроме INFO | `topic : "post-transaction" and not level : "INFO"` |
| Исключения движка | `service : "camunda" and message : "Exception"` |
| Падения пула соединений к БД | `service : "camunda" and message : "HikariPool"` |

Сохрани каждый запрос (Save → имя) — это твой набор для смены. `message` — полнотекстовое поле, по нему ищут; `level`, `topic`, `businessKey` — keyword-поля, по ним фильтруют и строят графики.

### D4. Дашборд логов

Visualize → **Lens**: (1) число записей во времени с разбивкой по `level`; (2) ошибки по `topic` (бар); (3) таблица последних ERROR с `businessKey` и `message`. Собери в дашборд «Payments logs». Агрегировать по `message` нельзя, это текстовое поле. Поэтому в хороших логах есть код ошибки отдельным keyword-полем.

### D5. Корреляция: от инцидента к логам

1. Сломай проводку (`New-Item -ItemType File flags\core_down`) и дождись инцидента в Cockpit.
2. Возьми из Cockpit business key экземпляра (вкладка с информацией об экземпляре) и найди его в Kibana.
3. Ты увидишь всю историю: `check-limits` и `aml-check` — `task completed`, потом три записи `task failed ... retries left 2 / 1 / 0` с интервалом 10 секунд.
4. Убери флаг и верни retries (Part A5): появится `task completed` на `post-transaction`.

Это типичный ответ L2 на вопрос «что случилось с платежом TX-...»: время каждой попытки, причина, кто и когда перезапустил. В банке вместо business key часто ищут по trace ID из OpenTelemetry (он есть в стеке банка) или по correlation ID из заголовка запроса.

### D6. Как читать Java stack trace

Запусти `docker compose run --rm --no-deps worker python load.py 1 --no-fee` и найди в Kibana `service : "camunda" and message : "PropertyNotFoundException"`. Благодаря multiline-парсеру вся трасса — один документ.

1. Первая строка — тип исключения и сообщение верхнего уровня: часто это обёртка, например `ProcessEngineException` с кодом `ENGINE-xxxxx`.
2. Иди вниз до последнего `Caused by:` — это корневая причина. Здесь — `PropertyNotFoundException: Cannot resolve identifier 'feeRate'`.
3. Под каждым `Caused by:` найди первую строку `at ...` из кода приложения (в банке пакет вида `ua.bank...`, а не `org.camunda` или `org.springframework`). Это место, которое правит разработчик.
4. `... 42 more` значит, что остальные кадры такие же, как выше, Java их не повторяет.

Сравнение с .NET: `Caused by:` в Java — это `InnerException` в .NET. Но в .NET `ToString()` печатает внешнее исключение первым, а внутренние через `--->` и `--- End of inner exception stack trace ---`, то есть корень приходится искать в середине вывода, а не в конце.

Java-исключения, которые L2 должен узнавать в лицо:

| Исключение | Что обычно значит |
| --- | --- |
| `NullPointerException` | Пришли неполные данные или баг; нужен payload и шаги воспроизведения для L3 |
| `SQLTransientConnectionException` / `HikariPool ... Connection is not available` | Пул соединений исчерпан: медленные запросы, утечка соединений или БД недоступна |
| `SocketTimeoutException` / `ConnectTimeoutException` | Внешняя система не отвечает или сеть; смотреть, у всех ли запросов или у части |
| `OutOfMemoryError: Java heap space` | Мало heap или утечка; собрать heap dump до рестарта, если позволяет процедура |
| `OptimisticLockingException` (Camunda) | Параллельное изменение экземпляра; движок повторит, это не инцидент, пока нет retries 0 |
| `ProcessEngineException: ENGINE-xxxxx` | Ошибка движка; по коду ищется в документации Camunda |

**Что спросят на интервью**

- Beats против Logstash: Filebeat лёгкий и только доставляет, Logstash умеет сложный парсинг и обогащение, но тяжелее. Часто их ставят цепочкой Filebeat → Logstash → Elasticsearch.
- Структурированные логи (JSON с `businessKey`, `traceId`, `errorCode`) против текста: по полям фильтруют и строят графики, текст — только полнотекстовый поиск.
- Персональные данные в логах: номер карты, IBAN, ФИО логировать нельзя или только с маскированием (PCI DSS, требования НБУ). Увидел PAN в логах — это отдельный инцидент безопасности.
- Место на диске Elasticsearch: при flood-stage watermark (по умолчанию 95%) индексы становятся read-only, логи перестают писаться. Хранение регулируют политиками ILM.
- ELK против Loki: Loki индексирует только лейблы, а не текст, поэтому дешевле, но поиск по тексту медленнее.

## Part E — Git и GitHub: найти коммит-виновник

К концу части ты находишь релиз, который сломал проверку комплаенса, оцениваешь влияние SQL-запросом и откатываешь через PR. L2 обычно не пишет фикс сам, но находит «что поменялось» и приходит в L3 с конкретным коммитом. Это сокращает разбор с часов до минут.

### E1. История из четырёх коммитов

Если `raif-lab` ещё не в git, сделай первый коммит: `git add . ; git commit -m "Add payment lab"`. Дальше три коммита, как в обычном спринте:

1. В `worker.py` поменяй текст `task completed` на `task completed ok` → `git commit -am "Clarify worker log message"`.
2. Замени `worker/aml.py` версией ниже → `git commit -am "Normalize counterparty names in AML scoring"`. Это и есть баг: строка приведена к нижнему регистру, а сравнение осталось с `"Offshore"`.
3. В `worker.py` поменяй `"retryTimeout": 10000` на `15000` → `git commit -am "Increase retry timeout"`.

```python
def aml_score(counterparty: str, amount: int) -> int:
    """0..100; 70 and above sends the payment to manual compliance review."""
    cp = counterparty.strip().lower()
    if "Offshore" in cp:
        return 85
    return 10 + amount % 50
```

### E2. Инцидент

Выкати «релиз»: `docker compose up -d --build worker`, включи фон (`docker compose --profile traffic up -d traffic`) и подожди 10 минут. Алертов нет, ошибок нет, платежи проходят даже быстрее обычного. В Tasklist перестали появляться задачи на ручную проверку. Запрос B8 из Part B теперь возвращает строки: офшорные платежи ушли без контроля. В банке это инцидент высокой серьёзности: технически всё «зелёное», а регуляторный риск реальный.

Ранний признак тут тоже был — не технический, а бизнесовый: доля платежей на ручной проверке упала до нуля. Запиши в постмортем как профилактику алерт на резкое изменение этой доли.

### E3. Что поменялось

```powershell
git log --oneline --since="1 day ago"
git log --oneline -- worker/aml.py
git log -p -2 -- worker/aml.py
git log -S "Offshore" --oneline
git blame worker/aml.py
```

`git log -S` (pickaxe) находит коммиты, где строка появилась или исчезла. `git blame` показывает, какой коммит последним трогал каждую строку. Между двумя релизами с тегами всё изменившееся покажет `git diff v1.4.0 v1.5.0 --stat`.

### E4. git bisect

Когда коммитов много и непонятно, куда смотреть, bisect ищет коммит двоичным поиском. Сохрани проверку как `check_aml.py` в корне и не добавляй её в git: неотслеживаемый файл сохранится при переключениях.

```python
import sys
sys.path.insert(0, "worker")
from aml import aml_score
sys.exit(0 if aml_score("ACME Offshore Ltd", 100) >= 70 else 1)
```

```powershell
git bisect start
git bisect bad HEAD
git bisect good <hash коммита "Add payment lab">
git bisect run python check_aml.py
git bisect reset
```

Bisect напечатает `<hash> is the first bad commit` — это «Normalize counterparty names». Если на машине Python вызывается как `py`, подставь его. Вручную то же делают командами `git bisect good` / `git bisect bad` на каждом шаге.

### E5. Откат через PR

```powershell
git switch -c hotfix/aml-offshore
git revert <hash плохого коммита>
git push -u origin hotfix/aml-offshore
```

`revert`, а не `reset`: история уже опубликована, и откат должен сам быть видимым коммитом. Открой PR на GitHub с описанием из пяти блоков: Problem, Impact (число платежей из B8), Root cause (коммит и строка), Fix, Verification. После мержа пересобери воркер и убедись, что B8 больше не растёт, а в Tasklist снова появляются задачи. Список business key из B8 уходит комплаенсу на ретроспективную проверку.

### E6. Тест, чтобы не повторилось

В тот же PR добавь `tests/test_aml.py`:

```python
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "worker"))
from aml import aml_score

def test_offshore_goes_to_review():
    assert aml_score("ACME Offshore Ltd", 100) >= 70

def test_regular_counterparty_passes():
    assert aml_score("Kyiv Retail", 100) < 70
```

И `.github/workflows/tests.yml` в корне репозитория. Если `raif-lab` лежит подпапкой в `ops-katas`, строка `working-directory` нужна; если это отдельный репозиторий, убери блок `defaults`:

```yaml
name: tests
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: raif-lab
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: {python-version: "3.12"}
      - run: pip install pytest
      - run: pytest -q
```

На интервью эта история рассказывается по STAR за 2 минуты: тихий бизнес-сбой без алертов → SQL показал масштаб → bisect нашёл коммит → revert через PR → тест и бизнес-алерт как профилактика.

## Part F — Jira Service Management и Confluence

К концу части в твоём Atlassian-сайте есть полный цикл одного инцидента: тикет со статус-апдейтами, эскалация в L3, change request на фикс, runbook, KB-статья и постмортем в Confluence. Тексты пиши по-английски: это заодно тренировка письменного английского для собеседования.

### F1. Сайт и проект

Заведи бесплатный Atlassian Cloud с Jira Service Management и Confluence (Free-план на atlassian.com). Создай сервис-проект из шаблона **IT service management** с ключом `PAY`. Шаблон сразу даёт типы Incident, Service request, Change, Problem, очереди и SLA «Time to first response» и «Time to resolution». Создай для эскалаций второй проект Jira (Scrum или Kanban) `PAYDEV` — это бэклог команды разработки.

### F2. Инцидент по учению G1

Заведи Incident в `PAY`, пока идёт учение «core banking недоступен». Summary: `Payments stuck at "Post to core banking": core banking timeouts`. Priority ставь по матрице Impact × Urgency, а не на глаз. Описание по шаблону:

```text
Impact: 14 outgoing payments delayed since 10:42; no data loss, no duplicates.
Symptoms: Camunda incidents (failedExternalTask) on PostTx; alert CamundaIncidentsOpen firing since 10:45.
Investigation: Kibana `topic:"post-transaction" and level:"ERROR"` -> "core banking timeout after 5000 ms" for all attempts.
Current status: core banking team engaged (ticket CORE-123). Retries will be restored after their confirmation.
Next update: 11:30.
```

Каждые 30 минут добавляй комментарий-апдейт для стейкхолдеров (Reply to customer) и отдельно технические заметки (Add internal note). Перед закрытием заполни Resolution и привяжи комментарием скриншот дашборда из Part C.

### F3. Эскалация в L3

Инцидент с лимитом (A5c) не чинится на L2 — заведи Bug в `PAYDEV` и свяжи его с инцидентом (Link issue → is caused by). Хороший баг разработчик берёт в работу без уточняющих вопросов:

```text
Title: Amount over hard limit creates an incident instead of a business rejection
Environment: payment-transfer v1, Camunda 7.24, worker 1.0
Steps to reproduce: start payment-transfer with amount=2000000 (load.py --amount 2000000)
Expected: payment rejected via BPMN error, customer notified, no incident
Actual: Check limits fails 3 times -> failedExternalTask incident; instance stuck
Evidence: processInstanceId=..., businessKey=TX-..., log line "amount 2000000 exceeds hard limit"
Frequency/impact: every payment over 1 000 000 UAH; ~3 per week in prod (estimate from B1)
Workaround: L2 cancels the instance and informs the business owner
Suggested fix: throw BPMN error LIMIT_EXCEEDED + boundary event "Reject transfer"
```

Именно этого ожидают от «взаимодействия с аналитиками, архитекторами, разработчиками и QA»: ты приходишь с доказательствами и предложением, а не с «у нас что-то сломалось».

### F4. Change request на хотфикс из Part E

Change в `PAY`, тип **Emergency**: инцидент активен, ждать планового CAB нельзя. Поля: Change risk, Implementation plan (собрать образ из hotfix-ветки, выкатить воркер), Backout plan (вернуть предыдущий образ), Test plan (pytest + B8 = 0 за 30 минут), ссылка на PR и инцидент. В банке любой деплой в прод идёт через change с утверждением. Emergency-change утверждают постфактум или сокращённым составом (ECAB).

### F5. JQL для смены

| Зачем | JQL |
| --- | --- |
| Открытые инциденты по приоритету | `project = PAY AND issuetype = Incident AND statusCategory != Done ORDER BY priority DESC, created ASC` |
| Мои нерешённые | `assignee = currentUser() AND resolution = Unresolved` |
| SLA уже нарушен | `project = PAY AND "Time to resolution" = breached()` |
| Повторяющаяся проблема за месяц | `project = PAY AND text ~ "core banking" AND created >= startOfMonth()` |
| Изменения на этой неделе | `project = PAY AND issuetype = Change AND created >= startOfWeek()` |

Сохрани первые два как фильтры и выведи их на Jira-дашборд. Повторяющиеся инциденты с одной причиной — повод завести Problem и искать корень, а не тушить каждый раз.

### F6. Confluence: runbook, KB, постмортем

Создай пространство **Payments Support** и три страницы:

1. **Runbook: Camunda incidents on payment-transfer.** Разделы: симптомы и алерты; ссылки на дашборды Grafana и Kibana; таблица решений «тип инцидента → причина → действие» из A5; команды REST и SQL; когда и кому эскалировать.
2. **KB: «Payment is waiting in Manual review».** Короткая статья для первой линии: как проверить (B4), нормальное время ожидания, что ответить клиенту. Подключи пространство к JSM как базу знаний (Project settings → Knowledge base), чтобы агентам предлагались статьи. Это прямой мост к твоей работе с KB для AI в ServiceNow.
3. **Postmortem: AML bypass for offshore counterparties (Part E).** Blameless-шаблон: Summary, Impact (число платежей и период), Timeline, Root cause (5 Whys), What went well / What went wrong, Action items с владельцем и датой. Привяжи к нему инцидент, change и PR.

**Словарь ITIL, который надо уметь объяснить одной фразой:** incident — восстановить сервис как можно быстрее; problem — найти и устранить причину повторяющихся инцидентов; known error — причина известна, есть workaround; change — любое изменение прода (standard, normal, emergency); service request — штатная просьба, не сбой; major incident — особая процедура с координатором и коммуникациями; SLA — обещание клиенту, OLA — договорённость между командами внутри, SLO — внутренняя цель по метрике.

В этой сессии у тебя подключён коннектор Atlassian. Когда пройдёшь F2–F6 руками, можно попросить меня заводить тикеты из учений G по этим шаблонам. Но на интервью важно уметь это самому.

## Part G — Учения: сломай → найди → почини → задокументируй

Девять сценариев покрывают типичные сбои L2 в платёжной BPM-системе. Проходи их при включённом фоне (`docker compose --profile traffic up -d traffic`) и с таймером. Порядок в каждом одинаковый: обнаружить → оценить влияние и severity → снять влияние → устранить причину → задокументировать. В тикете JSM отмечай время каждого шага.

| # | Как сломать | Симптом | Где смотреть | Как починить | Что оформить |
| --- | --- | --- | --- | --- | --- |
| G1 | `New-Item -ItemType File flags\core_down` | Инциденты на *Post to core banking*; WorkerErrorRatioHigh, CamundaIncidentsOpen | Cockpit, Kibana `topic:"post-transaction"`, B1 | Убрать флаг, массово вернуть retries (A5a) | Incident (F2), постмортем |
| G2 | `docker compose stop worker` | WorkerDown; инцидентов нет, очередь растёт | Prometheus /alerts, B2 | Запустить воркер, убедиться, что очередь разобрана | Incident, постмортем; action item «метрики движка не из воркера» |
| G3 | `New-Item -ItemType File flags\aml_slow` | AmlLatencyP95High, пропускная способность падает, ошибок 0 | Grafana p95, B6 | Убрать флаг (в жизни — владелец AML-сервиса) | Incident низкого приоритета |
| G4 | `docker compose run --rm --no-deps worker python load.py 3 --no-fee` | failedJob на *Calculate fee* | Cockpit (stack trace), B3, Kibana `service:"camunda"` | Добавить `feeRate` + retries (A5b) | Bug: нет валидации входных данных на старте |
| G5 | `docker compose run --rm --no-deps worker python load.py 1 --amount 2000000` | failedExternalTask на *Check limits* | Cockpit, Kibana | Отменить экземпляр по процедуре | Bug в L3 (F3) |
| G6 | Убрать `camunda:historyTimeToLive="P30D"` из BPMN, сделать деплой (A2) | HTTP 400 на деплое, сообщение про History Time To Live | Ответ curl, `logs/camunda/camunda.log` | Вернуть атрибут, повторить деплой | Failed change; action item «проверка BPMN в CI» |
| G7 | `docker compose stop postgres` | Ошибки HikariPool в Camunda, `engine unreachable` у воркера, `pg_up` пропал или 0 | Kibana, Prometheus | `docker compose start postgres`, проверить B1 и B7 — ни один платёж не потерян | Major incident; допиши алерт `PostgresDown` (`pg_up == 0`) |
| G8 | `docker compose stop filebeat` | В Kibana нет новых записей, всё остальное зелёное | Discover (время последнего документа), `_cat/indices` | `docker compose start filebeat`; он дочитает файлы с места остановки | Action item: алерт на отсутствие логов |
| G9 | Коммит из Part E | Нет алертов, Tasklist пуст, B8 возвращает строки | B8, git log / bisect | Revert через PR, список платежей комплаенсу | Incident, emergency change, постмортем |

**Дополнение к G7** — новое правило в `prometheus/alerts.yml` (после правки сделай reload, см. C4):

```yaml
      - alert: PostgresDown
        expr: pg_up == 0
        for: 1m
        labels: {severity: critical}
        annotations: {summary: "PostgreSQL for Camunda is down"}
```

**Сортировка по тому, что ловит сбой.** После всех девяти разложи их на три группы: видны в Cockpit (G1, G4, G5); видны только в метриках и логах (G2, G3, G7, G8); видны только в бизнес-данных (G9). G6 стоит отдельно: это неудачный change, а не сбой в работающей системе. Такая раскладка — готовый ответ на вопрос «как вы выявляете проблемы до того, как их заметит клиент».

**Целевое время на второй проход:** от алерта до понятной причины — 10 минут, до снятия влияния — 15 минут. Постмортемы пиши по G1, G2 и G9, остальным хватит тикета.

## Part H — On-call, банковский контекст, интервью

К концу части у тебя две отдежуренные смены со случайными сбоями. Ты можешь объяснить путь платежа в банке и отвечаешь вслух по-английски на 12 вопросов.

### H1. Симуляция дежурства

Сохрани `chaos.ps1` в `raif-lab` и добавь `.chaos-answer.log` в `.gitignore`:

```powershell
# Run in a separate window, then work on something else and react to alerts
$drills = @(
  @{ name = "core_down";   run = { New-Item -ItemType File flags\core_down -Force | Out-Null } },
  @{ name = "aml_slow";    run = { New-Item -ItemType File flags\aml_slow -Force | Out-Null } },
  @{ name = "worker_stop"; run = { docker compose stop worker | Out-Null } },
  @{ name = "no_fee";      run = { docker compose run --rm --no-deps worker python load.py 5 --no-fee | Out-Null } },
  @{ name = "pg_stop";     run = { docker compose stop postgres | Out-Null } }
)
Start-Sleep -Seconds (Get-Random -Minimum 300 -Maximum 1800)
$d = $drills | Get-Random
& $d.run
"$(Get-Date -Format s) $($d.name)" | Add-Content .chaos-answer.log
```

**Правила смены (2 часа).** Фон включён, открыты Grafana и http://localhost:9090/alerts, сам ты занимаешься другим делом. Запусти `powershell -File chaos.ps1` в отдельном окне и не смотри в `.chaos-answer.log`, пока сам не найдёшь причину. Протокол: acknowledge за 5 минут (тикет в JSM), первый апдейт за 15, дальше каждые 30 минут. В конце смены напиши handover-заметку: что случилось, что открыто, за чем следить. Потом сверь свой диагноз с логом и верни стенд в норму.

**Матрица severity** (пример; в банке будет своя, спроси про неё на интервью):

| Severity | Пример | Реакция дежурного |
| --- | --- | --- |
| Sev1 | Все платежи стоят (G7), утечка данных, обход комплаенса (G9) | Сразу major incident, звонок дежурному L3 и менеджеру |
| Sev2 | Часть платежей задерживается (G1, G2), близко cut-off | Работа по runbook, эскалация, если нет прогресса за 30 минут |
| Sev3 | Деградация без влияния на деньги (G3), единичные инциденты (G4, G5) | В рабочее время |
| Sev4 | Вопрос, косметика, запрос на доступ | Service request |

Правила ночной смены: действуй по runbook; один не делай рискованных изменений, которых там нет; эскалируй рано, а не героически; все действия с временем пиши в тикет.

### H2. Путь платежа в банке

Исходящий платёж проходит те же шаги, что в лабе, только их больше. Инициация (мобильный банк, клиент-банк) → валидация реквизитов (IBAN, ЕДРПОУ) и лимитов → финмониторинг и санкционный скрининг → проводка в АБС (core banking) → отправка в платёжную систему (межбанк в гривне — СЭП НБУ, валюта — SWIFT) → подтверждение → сверка.

| Понятие | Почему это важно для L2 |
| --- | --- |
| Операционный день и cut-off | Платёж после отсечки уйдёт завтра. Сбой за 30 минут до cut-off серьёзнее такого же сбоя утром |
| Идемпотентность и двойная проводка | **Таймаут не значит отказ.** Core мог провести платёж и не успеть ответить. В реальном G1 перед массовым retry надо убедиться, что шаг идемпотентен (ключ — business key), или проверить в АБС, какие платежи уже проведены |
| Сверка (reconciliation) | Сравнение BPM, АБС и платёжной системы в конце дня. Расхождения часто разбирает именно L2 |
| Карты: авторизация, клиринг, реверсал, chargeback | Холд на счёте есть, а списания нет — типичный вопрос клиента на поддержку |
| Финмониторинг (AML/KYC, санкции) | Операции от 400 000 грн подлежат пороговому мониторингу. Пропуск проверки (G9) — регуляторный риск, а не просто баг |
| Банковская тайна, PCI DSS, принцип четырёх глаз | Доступ к проду по заявке и на время, аудит действий, правка данных с подтверждением второго человека |
| Change freeze и BCP | В конце месяца и года релизы запрещены. У банка есть план непрерывности на случай блэкаута и тревоги (в вакансии упомянуты укрытия и генераторы), RPO и RTO заданы для каждой системы |

### H3. Мост из Sitecore

На интервью связывай новое со старым. PublishQueue и EventQueue в Sitecore — то же, что очередь external tasks и таблица jobs: ты уже разбирал застрявшие очереди SQL-запросами. Кастомизации клиентов (пайплайны, процессоры) — то же, что BPMN-модели от продуктовых команд: надо отличить баг платформы от бага модели. Kibana и Application Insights ты уже знаешь. KB-статьи для AI в ServiceNow — сильный аргумент к пункту «поддерживать базу знаний».

### H4. 12 вопросов для ответа вслух

Отвечай по-английски, 1–2 минуты на вопрос, записывай себя. Можешь надиктовать ответы мне — я проверю содержание, произношение и оценю уровень.

| # | Question | Что должно прозвучать |
| --- | --- | --- |
| 1 | Tell me about your L2 support experience. | 17 лет enterprise-прода, RCA, SQL, Azure, KB для AI; один конкретный кейс |
| 2 | Walk me through a P1 incident at 3 a.m. | Acknowledge → impact → severity → runbook → mitigate → escalate → updates → postmortem |
| 3 | A customer says their payment is stuck. How do you investigate? | Business key → Cockpit/REST → тип инцидента → логи → решение (A5, D5) |
| 4 | failedJob vs failedExternalTask — what's the difference? | Кто выполняет шаг (движок или воркер), где искать причину, как вернуть retries |
| 5 | When would you NOT retry a failed step? | Ошибка данных, бизнес-отказ, неизвестный исход неидемпотентной проводки |
| 6 | How do you detect problems before customers notice? | RED, backlog, бизнес-метрики, три группы из Part G |
| 7 | Tell me about the hardest root cause you found. | Одна история из Sitecore по STAR, с цифрами |
| 8 | How do you escalate to developers? | Шаблон из F3: воспроизведение, доказательства, влияние, workaround |
| 9 | How do you use Grafana, Prometheus and ELK together? | Метрики говорят «что и сколько», логи — «почему и у кого»; переход по времени и ключу |
| 10 | Which SQL would you run during an investigation? | B1, B2, B6, B8; только SELECT в проде |
| 11 | Why does a bank need change management? | Риск, аудит, регулятор, backout plan; emergency change |
| 12 | How do you keep a knowledge base useful? | Статья после каждого нового инцидента, владелец и дата пересмотра, опыт ServiceNow AI |

Вопросы от тебя в конце интервью: какая версия Camunda и есть ли план перехода на 8; как устроен график on-call и как оплачивается; где граница между L2 и L3; сколько инцидентов в неделю и какие самые частые.

## Camunda 8 — знакомство (опционально)

За 2 часа ты поднимаешь Camunda 8 локально, воспроизводишь инцидент в Operate и можешь сравнить две версии на интервью. Код воркера из лабы под 8 не подойдёт: там другой API и другие расширения BPMN.

1. Останови Camunda 7, чтобы освободить порт 8080: `docker compose stop camunda worker traffic`.
2. Скачай Camunda 8 Run для Windows по ссылке из документации (раздел «Документация»). Нужен OpenJDK 21+; второй вариант — запуск через Docker.
3. `.\c8run.exe start` (или `.\c8run.exe start --docker`). Operate откроется сам, логин demo / demo. В Docker-режиме порты могут отличаться, проверь через `docker ps`.
4. В Camunda Desktop Modeler создай диаграмму типа *Camunda 8*: Start → exclusive gateway с двумя условиями `=amount > 100` и `=amount <= 100` → два End. Задеплой из Modeler в локальный c8run.
5. Запусти экземпляр **без** переменной `amount`. В Operate появится инцидент на gateway: условие не вычисляется. Добавь переменную `amount` в экземпляр и нажми **Retry** — полная аналогия A5b.
6. Открой метрики: http://localhost:9600/actuator/prometheus. В отличие от лабы на 7, Prometheus-метрики движка тут есть из коробки.
7. Останови: `.\c8run.exe stop`, и верни лабу: `docker compose start camunda worker`.

|  | Camunda 7 | Camunda 8 |
| --- | --- | --- |
| Движок | Встроен в Java-приложение или Run, состояние в реляционной БД | Zeebe: отдельный кластер со своим хранилищем |
| Операционный UI | Cockpit | Operate |
| Воркеры | Java delegate или external task (REST) | Job workers (gRPC/REST), только внешние |
| Язык выражений | JUEL `${...}` | FEEL `=...` |
| SQL-диагностика | Таблицы `ACT_*` (Part B) | Нет SQL по runtime; данные для Operate — в Elasticsearch/OpenSearch |
| Метрики | Через приложение или экспортер | Prometheus endpoint из коробки |
| Статус | CE 7.24 — последний релиз (октябрь 2025); EE поддерживается до апреля 2030 | Актуальная платформа, куда Camunda ведёт клиентов |

## Самопроверка и уборка

Отмечай пункт, когда делаешь его без подсказок.

- [ ] Поднимаю стенд с нуля и проверяю все сервисы за 15 минут
- [ ] По business key нахожу платёж в Cockpit, REST, SQL и Kibana
- [ ] Объясняю разницу failedJob и failedExternalTask и действие для каждого
- [ ] Массово возвращаю retries через REST и пишу аннотацию к инциденту
- [ ] Пишу B1, B2, B6 и B8 из головы и перевожу их на Oracle
- [ ] Собираю дашборд RED в Grafana и объясняю counter, gauge и histogram
- [ ] Объясняю, почему G2, G3 и G9 не дают инцидентов и какие алерты их ловят
- [ ] Раскручиваю Java stack trace до корневой причины и сравниваю с .NET
- [ ] Нахожу коммит-виновник через `git log -S` и `git bisect run`
- [ ] Пишу инцидент, эскалацию в L3 и change request по-английски по шаблонам F2–F4
- [ ] Отдежурил две смены с `chaos.ps1` и нашёл причину быстрее 10 минут
- [ ] Объясняю, почему таймаут проводки нельзя слепо перезапускать
- [ ] Отвечаю вслух на 12 вопросов из H4

**Уборка.** Остановить стенд с сохранением данных: `docker compose --profile traffic stop`. Удалить всё вместе с базой и индексами: `docker compose --profile traffic down -v`, потом `Remove-Item -Recurse logs\*\*`. В облаке ничего не создаётся, кроме бесплатного Atlassian-сайта: его стоит оставить и показать на интервью вместе с репозиторием `ops-katas/raif-lab`.

## Официальная документация

Статус Camunda 7 и запуск c8run проверены 6 декабря 2026; остальное — справочники для работы над частями.

| Тема | Ссылка |
| --- | --- |
| Camunda 7 Docker и Run | [Run Camunda 7 using Docker (7.24)](https://docs.camunda.org/manual/7.24/installation/docker/) · [образ на Docker Hub](https://hub.docker.com/r/camunda/camunda-bpm-platform) · [переменные DB\_\* в репозитории образа](https://github.com/camunda-community-hub/docker-camunda-bpm-platform) |
| Camunda 7: инциденты и external tasks | [Incidents](https://docs.camunda.org/manual/7.24/user-guide/process-engine/incidents/) · [External Tasks](https://docs.camunda.org/manual/7.24/user-guide/process-engine/external-tasks/) · [REST API 7.24](https://docs.camunda.org/rest/camunda-bpm-platform/7.24/) |
| Конец жизни Camunda 7 | [Объявление о EOL Community Edition](https://forum.camunda.io/t/important-update-camunda-7-community-edition-end-of-life-announced/50921) · [Продление поддержки Enterprise до 2030](https://camunda.com/blog/2025/02/camunda-7-enterprise-end-of-life-extension/) |
| Camunda 8 Run | [Developer quickstart — Camunda 8 Run](https://docs.camunda.io/docs/8.8/self-managed/quickstart/developer-quickstart/c8run/) · [Troubleshooting (порты 8080, 26500, 9600)](https://docs.camunda.io/docs/self-managed/quickstart/developer-quickstart/c8run-troubleshooting/) |
| Prometheus | [Querying basics](https://prometheus.io/docs/prometheus/latest/querying/basics/) · [Alerting rules](https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/) · [Histograms](https://prometheus.io/docs/practices/histograms/) |
| Grafana | [Dashboards](https://grafana.com/docs/grafana/latest/dashboards/) · [Variables](https://grafana.com/docs/grafana/latest/dashboards/variables/) |
| Elastic | [Filebeat filestream input](https://www.elastic.co/guide/en/beats/filebeat/8.17/filebeat-input-filestream.html) · [KQL](https://www.elastic.co/guide/en/kibana/8.17/kuery-query.html) · [Elasticsearch без security в Docker](https://discuss.elastic.co/t/is-docker-compose-supported-for-a-single-node-elasticsearch-setup/313071/5) |
| Git | [git bisect](https://git-scm.com/docs/git-bisect) · [git log -S](https://git-scm.com/docs/git-log) |
| Jira и Confluence | [Jira Service Management Cloud](https://support.atlassian.com/jira-service-management-cloud/) · [JQL](https://support.atlassian.com/jira-software-cloud/docs/use-advanced-search-with-jira-query-language-jql/) |
