# Block 5 Lab — Bank L2: Camunda, Prometheus/Grafana, ELK, Jira/Confluence

Dec 6, 2026 · Dmytro Baranov

**Status:** `AI-generated · To verify`

An L2 Application Support role at a Ukrainian bank. Blocks 1, 2 and 4 cover Kubernetes, Linux/Docker, Azure and incident analysis. Block 5 adds what they lack: Camunda, Prometheus/Grafana, ELK, Jira/Confluence, on-call and the banking domain. About 37 hours of new work plus 5.5 hours of review.

## Requirements coverage

No lab fully covers any of the 13 requirements. Six were covered by no lab at all: Camunda, Prometheus/Grafana, ELK, Jira/Confluence, on-call and the banking domain. The other seven are covered partly.

| Role requirement | What the labs already have | What was missing → where we cover it |
| --- | --- | --- |
| L2 application and software support | Block 1 Part B (pod triage), Block 2 Part E (Linux/Docker/Terraform), Block 4 Part D (.NET + Azure incidents) | No BPM/Java application → Part A, Part G |
| Hands-on Camunda | — | Everything → Part A, B, G; Camunda 8 for general understanding |
| Grafana, Prometheus | — (Block 2 monitoring is on Azure Monitor/KQL) | Everything → Part C |
| ELK Stack | — (Blocks 2 and 4 keep logs in Log Analytics) | Everything → Part D |
| Log analysis, early warning signs | Block 1 B, Block 2 D (KQL, alerts), Block 4 C5 | Alerts on queue, latency and error ratio before customers complain → Part C; correlation by business key → Part D |
| Basic SQL | Block 4 A2 (only a user in Azure SQL); the SQL practicum from the CSMS plan | Investigation queries, the PostgreSQL/Oracle dialect → Part B |
| Git, GitHub | The ops-katas repositories, Azure Repos in Block 2 C | Git as an investigation tool: log, blame, bisect, revert → Part E |
| Jira and Confluence | — | Everything → Part F |
| Changes, requests, alerts, incidents | Alerts in Block 2 D, incident analysis in Blocks 1/2/4 | The ITIL process in a ticketing system: incident, service request, change → Part F |
| On-call for incidents | — | Everything → Part H (on-call simulation) |
| Knowledge base and documentation | Postmortems in Block 4 D; KB articles in the CSMS testbed plan | Confluence: runbook, KB article, postmortem template → Part F |
| Working with analysts, architects, dev, QA | — (indirectly the Sitecore experience) | Escalation to L3 with reproduction steps → Part F; interview stories → Part H |
| Banking systems and processes | — | A payment process with AML in Part A; the domain (interbank payments, cards, reconciliation, financial monitoring) → Part H |

From the bank's stack, Kubernetes is covered by Block 1. Kafka is not required for the role: it is in the CSMS testbed plan and can wait. The bank's main language is Java, so reading Java stack traces is part of Part D.

## Plan and hours

In total 42.5 hours of required work (37 new + 5.5 review) and 2 optional hours. At 3 hours a day that is about 15 working days, or three weeks.

| # | What we do | Source | Hours | Week | Result |
| --- | --- | --- | --- | --- | --- |
| 1 | Set up the environment: compose, BPMN, worker, service checks | Block 5 · Environment | 2 | 1 | 8 containers healthy/running |
| 2 | Camunda 7: payment process, Cockpit, REST, incidents, retries | Block 5 · Part A | 5 | 1 | You can find an incident, understand the cause and restart the step |
| 3 | SQL on the engine tables | Block 5 · Part B | 3 | 1 | 7 of your own investigation queries in the repository |
| 4 | Prometheus and Grafana: a dashboard and 5 alerts | Block 5 · Part C | 5 | 1 | A 6-panel dashboard, alerts fire in the drills |
| 5 | ELK: log shipping, KQL, Java stack traces | Block 5 · Part D | 5 | 2 | Saved Kibana queries and an error dashboard |
| 6 | Git: find the culprit commit, revert, PR | Block 5 · Part E | 2 | 2 | A PR with the revert and an impact description |
| 7 | Jira Service Management and Confluence | Block 5 · Part F | 4 | 2 | Incident, L3 escalation, change, KB article, postmortem |
| 8 | Drills: 9 scenarios break → fix → document | Block 5 · Part G | 6 | 2 | 9 tickets and 3 postmortems |
| 9 | On-call simulation, banking domain, interview questions | Block 5 · Part H | 5 | 3 | 2 on-call shifts, answers to 12 questions out loud in English |
| 10 | Review: K8s triage (4 scenarios) | Block 1 · Part B | 2 | 3 | Without hints, 10 minutes per scenario |
| 11 | Review: Linux/Docker incidents (disk, Traefik, Keycloak) | Block 2 · Part E | 2 | 3 | Same |
| 12 | Review: incidents and postmortems on .NET + Service Bus | Block 4 · Part D | 1.5 | 3 | One interview story about the DLQ |
| 13 | Camunda 8: c8run, Operate, metrics (optional) | Block 5 · Camunda 8 | 2 | 3 | You can compare C7 and C8 in an interview answer |

If the interview comes earlier, cut down to 1, 2, 4, 5, 7 and 9: that is 26 hours and all the requirements that get tested most. Block 3 (Asterisk) is not relevant to this role.

## Environment

The whole stand starts with one command, `docker compose up -d --build`, and takes about 5 GB of memory. What's inside: a money transfer process in Camunda 7 on PostgreSQL; a Python worker executes the steps and exposes metrics to Prometheus and JSON logs to ELK.

| Service | Port | Login | Purpose |
| --- | --- | --- | --- |
| camunda (Camunda 7.24 Run) | 8080 | http://localhost:8080/camunda/app/ · demo / demo | Cockpit, Tasklist, REST `/engine-rest` |
| postgres | 5432 | camunda / camunda | Engine database, Part B |
| worker | 8000 | http://localhost:8000/metrics | Executes external tasks, metrics, logs |
| traffic (profile) | — | — | Background payments for Parts C, G, H |
| prometheus | 9090 | http://localhost:9090 | Metrics and alerts |
| postgres-exporter | 9187 (inside the network) | — | PostgreSQL metrics |
| grafana | 3000 | admin / admin | Dashboard |
| elasticsearch · kibana · filebeat | 9200 · 5601 | http://localhost:5601 | Logs |

Camunda 7 Community Edition got its last release, 7.24, in October 2025; there are no further CE updates, while Enterprise is supported until April 2030. Banks often run 7 and plan a move to 8, so the lab is built on 7 with an introduction to 8 at the end.

**Preparation.** Docker Desktop: Settings → Resources → Memory at least 6 GB. If Elasticsearch fails with `max virtual memory areas vm.max_map_count [65530] is too low`, run `wsl -d docker-desktop sysctl -w vm.max_map_count=262144` in PowerShell and restart the container.

**Folders** (PowerShell, inside your `ops-katas`):

```powershell
mkdir bank-lab; cd bank-lab
mkdir bpmn, worker, prometheus, filebeat, flags, logs\worker, logs\camunda, grafana\provisioning\datasources
"logs/`nflags/*`n" | Out-File -Encoding ascii .gitignore
```

**`docker-compose.yml`:**

```yaml
name: bank-lab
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

Security in Elasticsearch is turned off on purpose: this is a local stand. In a bank ELK always runs with TLS and roles, and it is worth saying so in the interview.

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

**`worker/aml.py`** — risk scoring lives in a separate module; you will need it in Part E:

```python
def aml_score(counterparty: str, amount: int) -> int:
    """0..100; 70 and above sends the payment to manual compliance review."""
    if "Offshore" in counterparty:
        return 85
    return 10 + amount % 50
```

**`worker/worker.py`** — fetches tasks for three topics, writes JSON logs and metrics, and every 15 s asks the engine for the incident count and the backlog:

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

**`worker/load.py`** — a payment generator; it runs as a separate container, so it works even when the worker is stopped:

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

**`prometheus/alerts.yml`** (explained in Part C):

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

**`filebeat/filebeat.yml`** — the worker writes JSON, Camunda writes text with multi-line Java stack traces:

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

**Start and check:**

```powershell
docker compose up -d --build
docker compose ps
curl.exe -s http://localhost:8080/engine-rest/engine
```

Expected: all services `running`, postgres `healthy`, the engine answers `[{"name":"default"}]`. Camunda takes 30–60 seconds to start; until it is ready the worker logs `engine unreachable`, which is normal. On http://localhost:9090/targets all three targets are `UP`. If Camunda can't write to `logs/camunda` (happens on Linux), run `chmod 777 logs/camunda`.

## Part A — Camunda 7: payment process, Cockpit, REST

By the end of this part you run a payment through all the steps, see three types of incidents and know the right L2 action for each: restart, fix the data or escalate.

**The process.** A transfer goes through five steps. *Calculate fee* is an expression the engine executes asynchronously (a job). *Check limits*, *AML screening* and *Post to core banking* are external tasks picked up by the worker. If the AML score is 70 or higher, the payment goes to compliance for manual review (a user task).

### A1. BPMN

Save it as `bpmn/payment-transfer.bpmn`. You can open and edit the diagram (the `BPMNDiagram` section) in the free Camunda Modeler.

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

### A2. Deployment

```powershell
curl.exe -s -F "deployment-name=payment-transfer" -F "deploy-changed-only=true" -F "data=@bpmn/payment-transfer.bpmn" http://localhost:8080/engine-rest/deployment/create
```

The response contains `deployedProcessDefinitions` with the key `payment-transfer:1:...`. Cockpit (Processes) shows the process definition with its diagram. With `deploy-changed-only=true`, redeploying the same file doesn't create a new version.

### A3. The happy path

```powershell
docker compose run --rm --no-deps worker python load.py 1 --amount 15000 --cp "Kyiv Retail"
docker compose logs worker --tail 10
```

The worker logs show three `task completed` lines with the same `businessKey`. The instance is already gone from Cockpit: Cockpit Community shows only **running** instances. Look for the completed payment in history:

```powershell
irm "http://localhost:8080/engine-rest/history/process-instance?processInstanceBusinessKey=TX-XXXXXXXX"
irm "http://localhost:8080/engine-rest/history/variable-instance?processInstanceId=<id from the response above>" | ft name, type, value
```

### A4. Manual compliance review

```powershell
docker compose run --rm --no-deps worker python load.py 1 --amount 2400 --cp "ACME Offshore Ltd"
```

The instance stops at *Manual review*: in Cockpit the token sits on the user task. Open Tasklist (http://localhost:8080/camunda/app/tasklist); the task is assigned to demo. Press **Complete** and the payment moves on. This is a wait state: the engine commits the transaction and waits for a person. Exactly these steps raise the most "why is the payment stuck" questions.

### A5. Three types of incidents

A Camunda incident appears when a step has run out of retries. While retries are above 0, the engine or the worker retries by itself and Cockpit shows nothing red. That is why incidents alone are not enough for monitoring (see Part C).

**(a) failedExternalTask — an external system is down.**

```powershell
New-Item -ItemType File flags\core_down
docker compose run --rm --no-deps worker python load.py 3
```

After \~30 seconds (3 attempts with a 10 s pause) incidents appear on *Post to core banking*. In Cockpit: Processes → payment-transfer → the red number on the step → the **Incidents** tab: type, the message `core banking timeout after 5000 ms`, time. This is a technical error: the data is correct, the cause is outside. L2 action: make sure core banking is available again and give retries back to **all** such tasks at once.

```powershell
Remove-Item flags\core_down
$body = @{ retries = 3; externalTaskQuery = @{ topicName = "post-transaction"; noRetriesLeft = $true } } | ConvertTo-Json
irm -Method Put -Uri http://localhost:8080/engine-rest/external-task/retries -ContentType "application/json" -Body $body
```

One at a time, you do this in Cockpit with the **Increment number of retries** button on the incident. Add an annotation to the incident (the icon next to the message) with the ticket number, so a colleague on the next shift understands who touched the instance and why.

**(b) failedJob — a data error.**

```powershell
docker compose run --rm --no-deps worker python load.py 2 --no-fee
```

*Calculate fee* fails: the expression has no `feeRate` variable. This is an engine **job**; the worker has nothing to do with it. Open the incident in Cockpit and click the message: you will see a Java stack trace with `PropertyNotFoundException: Cannot resolve identifier 'feeRate'`. Restarting without fixing the data fails again. First add the variable (Cockpit → instance → Variables → **Add variable**: `feeRate`, Double, `0.005`), then give retries back. The same through REST:

```powershell
$pi = "<processInstanceId>"
irm -Method Put -Uri "http://localhost:8080/engine-rest/process-instance/$pi/variables/feeRate" -ContentType "application/json" -Body '{"value":0.005,"type":"Double"}'
$job = (irm "http://localhost:8080/engine-rest/job?processInstanceId=$pi")[0].id
irm -Method Put -Uri "http://localhost:8080/engine-rest/job/$job/retries" -ContentType "application/json" -Body '{"retries":1}'
```

In a bank, editing payment data by hand almost always goes through a ticket with approval (the four-eyes principle). In the interview, say that first, then explain how it is done technically.

**(c) A business rejection modelled as a technical error.**

```powershell
docker compose run --rm --no-deps worker python load.py 1 --amount 2000000
```

*Check limits* fails three times and raises an incident. Retrying is useless: the amount won't change. This is a design defect. A limit rejection should be a BPMN error with a boundary event leading to a "Reject transfer" branch, not an incident. L2 action: don't restart; file a bug for the team (Part F) and cancel the instance by procedure — Cockpit → **Cancel** with a reason, or `DELETE /process-instance/{id}`.

### A6. REST cheat sheet for L2

| Question | Request |
| --- | --- |
| Is the engine alive? | `GET /engine-rest/engine` |
| Which process version is active? | `GET /process-definition?key=payment-transfer&latestVersion=true` |
| Find a payment by business key | `GET /process-instance?businessKey=TX-...` |
| Where is the instance now? | `GET /process-instance/{id}/activity-instances` |
| Instance variables | `GET /process-instance/{id}/variables` |
| All incidents of a given type | `GET /incident?incidentType=failedExternalTask` |
| External tasks with no retries left | `GET /external-task?noRetriesLeft=true` |
| Give retries back | `PUT /external-task/{id}/retries` · `PUT /job/{id}/retries` |
| Completed payments | `GET /history/process-instance?processInstanceBusinessKey=TX-...` |
| Cancel an instance | `DELETE /process-instance/{id}` |

**What the interview will ask**

- External task vs Java delegate: the worker is separate from the engine, can be written in any language, scales separately, and a worker crash doesn't bring the engine down.
- Wait states and async continuations: the engine commits the transaction at a user task, receive task, timer and `asyncBefore/asyncAfter`. An error after the last commit rolls the instance back to it.
- Job executor and retries: 3 attempts by default; the cycle is set with `camunda:failedJobRetryTimeCycle`, for example `R5/PT5M`.
- `OptimisticLockingException` in the logs: two transactions changed the same instance; the engine retries by itself, usually not an incident.
- `historyTimeToLive` and history cleanup: without them the `ACT_HI_*` tables grow forever; since 7.20 a deployment without a TTL is rejected by default (this is drill G6).

## Part B — SQL on the engine tables

By the end of this part you have a `sql/investigate.sql` file with queries that answer L2 questions without Cockpit: what failed, what is stuck, where it is slow, who is affected. This is the "basic SQL" from the role, on a real schema.

**Connecting:**

```powershell
docker compose exec postgres psql -U camunda -d camunda
```

```sql
\dt act_*
```

Table prefixes: `ACT_RE_*` — deployed processes, `ACT_RU_*` — what is running now, `ACT_HI_*` — history, `ACT_GE_*` — shared data (stack traces, files), `ACT_ID_*` — users. Before the queries, start background load: `docker compose run --rm --no-deps worker python load.py 30`, plus a few payments with `--no-fee` and `--cp "ACME Offshore Ltd"`.

**The main rule: SELECT only.** Engine state is changed through REST or Cockpit. A direct `UPDATE ACT_RU_*` bypasses the engine's cache and logic and can break an instance for good. Saying this in an interview is a good sign of maturity.

**B1. Open incidents with the payment's business key:**

```sql
SELECT i.incident_type_, i.activity_id_, i.incident_timestamp_,
       e.business_key_, left(i.incident_msg_, 80) AS msg
FROM act_ru_incident i
JOIN act_ru_execution e ON e.id_ = i.proc_inst_id_
ORDER BY i.incident_timestamp_ DESC;
```

**B2. The external task backlog by topic:**

```sql
SELECT topic_name_,
       count(*)                                     AS total,
       count(*) FILTER (WHERE lock_exp_time_ > now()) AS locked,
       count(*) FILTER (WHERE retries_ = 0)          AS no_retries
FROM act_ru_ext_task
GROUP BY topic_name_;
```

A high `total` with a low `locked` means nobody picks the tasks up (the worker is down or not subscribed to the topic). A high `no_retries` means incidents.

**B3. Failed jobs and their stack traces:**

```sql
SELECT j.id_, j.retries_, j.exception_msg_,
       left(convert_from(b.bytes_, 'UTF8'), 600) AS stacktrace
FROM act_ru_job j
LEFT JOIN act_ge_bytearray b ON b.id_ = j.exception_stack_id_
WHERE j.retries_ = 0;
```

**B4. Payments waiting for a person, and for how long:**

```sql
SELECT t.name_, t.assignee_, e.business_key_,
       date_trunc('second', now() - t.create_time_) AS waiting
FROM act_ru_task t
JOIN act_ru_execution e ON e.id_ = t.proc_inst_id_
ORDER BY t.create_time_;
```

**B5. Payment variables by business key:**

```sql
SELECT name_, type_, text_, long_, double_
FROM act_ru_variable
WHERE proc_inst_id_ = (SELECT proc_inst_id_ FROM act_ru_execution
                       WHERE business_key_ = 'TX-XXXXXXXX' LIMIT 1);
```

**B6. The slowest steps by history:**

```sql
SELECT act_id_, count(*) AS runs,
       round(avg(duration_) / 1000.0, 2) AS avg_s,
       round(max(duration_) / 1000.0, 2) AS max_s
FROM act_hi_actinst
WHERE proc_def_key_ = 'payment-transfer' AND end_time_ IS NOT NULL
GROUP BY act_id_
ORDER BY avg_s DESC;
```

*Manual review* will be first, and that is normal: a person waits there. If *AML screening* is at the top, the worker or an external service is slow (drill G3).

**B7. Throughput by hour:**

```sql
SELECT date_trunc('hour', start_time_) AS hour,
       count(*)          AS started,
       count(end_time_)  AS finished,
       round(avg(duration_) / 1000.0, 1) AS avg_s
FROM act_hi_procinst
WHERE proc_def_key_ = 'payment-transfer'
GROUP BY 1 ORDER BY 1 DESC;
```

**B8. Impact assessment: offshore payments that went through without manual review** (needed in Part E and G9):

```sql
SELECT p.business_key_, p.start_time_
FROM act_hi_procinst p
JOIN act_hi_varinst v ON v.proc_inst_id_ = p.id_
     AND v.name_ = 'counterparty' AND v.text_ LIKE '%Offshore%'
WHERE NOT EXISTS (SELECT 1 FROM act_hi_actinst a
                  WHERE a.proc_inst_id_ = p.id_ AND a.act_id_ = 'ManualReview')
  AND p.end_time_ IS NOT NULL;
```

Right now the query should return 0 rows. After the "bad" commit in Part E it shows how many payments went through without a compliance check. That is the number people ask for first.

**B9. Health of the database itself:**

```sql
-- what is running right now and what it waits for
SELECT pid, state, wait_event_type, date_trunc('second', now() - query_start) AS running, left(query, 70)
FROM pg_stat_activity WHERE state <> 'idle' ORDER BY running DESC NULLS LAST;

-- the largest engine tables
SELECT relname, pg_size_pretty(pg_total_relation_size(relid)) AS size
FROM pg_statio_user_tables ORDER BY pg_total_relation_size(relid) DESC LIMIT 10;
```

On a live system the top is almost always `act_hi_*` and `act_ge_bytearray`. That means history cleanup is not configured or can't keep up.

**The same queries in Oracle** (the main database at many banks, and one you have worked with): the table names are the same, only in upper case (`ACT_RU_INCIDENT`). `LIMIT 1` → `FETCH FIRST 1 ROWS ONLY`, `now()` → `SYSTIMESTAMP`. `count(*) FILTER (WHERE ...)` → `SUM(CASE WHEN ... THEN 1 ELSE 0 END)`. A stack trace from a BLOB: `UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(bytes_, 2000, 1))`. Rewrite B2 and B3 for Oracle on paper: interviews ask such questions.

## Part C — Prometheus and Grafana: early signs

By the end of this part you have a 6-panel dashboard and 5 alerts. You will see the main point first-hand: the most dangerous failures produce no incident and no error. This is the "spotting early warning signs before the problem happens" from the role.

### C1. Background load

```powershell
docker compose --profile traffic up -d traffic
```

Every 30 seconds 5 payments start. Payments with an offshore counterparty pile up in Tasklist; close them in a batch once a day or just ignore them. To stop the background load: `docker compose stop traffic`.

### C2. PromQL in Prometheus

Open http://localhost:9090 → **Query** and run each query in Graph mode.

| Question | PromQL |
| --- | --- |
| Who is alive? | `up` |
| Tasks per second by topic and result | `sum by (topic, result) (rate(worker_tasks_total[5m]))` |
| Error ratio | `sum by (topic) (rate(worker_tasks_total{result="error"}[5m])) / sum by (topic) (rate(worker_tasks_total[5m]))` |
| p95 processing time | `histogram_quantile(0.95, sum by (le, topic) (rate(worker_task_duration_seconds_bucket[5m])))` |
| Open incidents | `camunda_open_incidents` |
| Backlog without a worker | `camunda_external_tasks_backlog` |
| PostgreSQL connections | `sum by (state) (pg_stat_activity_count{datname="camunda"})` |

Three metric types you need to be able to explain. A **counter** only grows (`worker_tasks_total`) and is useless on its own — you look at `rate()` or `increase()`. A **gauge** goes up and down (`camunda_open_incidents`); you read its value as is. A **histogram** is a set of counters per bucket `_bucket{le=...}`, from which percentiles are computed. A percentile is approximate: its accuracy depends on the bucket boundaries.

### C3. A Grafana dashboard

Go to http://localhost:3000 (admin / admin), Dashboards → New → Add visualization, data source Prometheus. Build the panels yourself — that is how you learn to read other people's dashboards at a bank.

| Panel | Type | Query and settings |
| --- | --- | --- |
| Throughput | Time series | tasks/s by topic, legend `{{topic}} {{result}}` |
| Error ratio | Stat | the error ratio without `by`, unit Percent (0.0-1.0), thresholds: yellow 0.01, red 0.1 |
| p95 latency | Time series | p95 by topic, unit seconds |
| Backlog | Time series | `camunda_external_tasks_backlog`, threshold line at 20 |
| Open incidents | Stat | `sum(camunda_open_incidents)`, red when above 0 |
| DB connections | Time series | connections by state |

Add a dashboard variable `topic` (Settings → Variables → Query: `label_values(worker_tasks_total, topic)`) and put `{topic=~"$topic"}` into the queries. Save the dashboard, export the JSON (Share → Export) to `grafana/dashboards/payments.json` and commit it.

### C4. Alerts

The rules are in `prometheus/alerts.yml` (the Environment section); their state is at http://localhost:9090/alerts. An alert goes through inactive → pending → firing. `for` sets how long the condition must hold, so a single spike doesn't wake the on-call engineer at night. After editing the file: `curl.exe -X POST http://localhost:9090/-/reload`.

| Alert | What it catches | Why it is an early signal | First L2 action |
| --- | --- | --- | --- |
| WorkerDown | The worker doesn't answer the scrape | Payments pile up silently, there are no incidents | `docker compose ps`, worker logs, restart |
| CamundaIncidentsOpen | Steps with no retries | Rather a late signal: the retries are already gone | Cockpit → incident type → Part A5 |
| ExternalTaskBacklogGrowing | Tasks wait longer than usual | Customers haven't noticed the delay yet | Is the worker alive, is an external service slow |
| WorkerErrorRatioHigh | More than 10% of attempts fail | Errors appear before the retries run out | Kibana logs by `level: ERROR`, grouped by message |
| AmlLatencyP95High | The AML step takes longer than 3 s | Degradation without a single error | Contact the AML service owner, watch the backlog |

### C5. Experiment: failures without incidents

1. `docker compose stop worker`. After \~1 minute WorkerDown goes to firing. Cockpit shows no incidents, yet B2 in SQL shows a growing `total`. The backlog metric disappeared together with the worker: in the lab the worker itself exposes it. The lesson: monitoring must not live inside what it monitors. In production the engine metrics come from a separate exporter or from the application embedding the engine (Spring Boot Actuator).
2. `docker compose start worker`. The backlog drains; Throughput shows a spike, then a return to normal.
3. `New-Item -ItemType File flags\aml_slow`. After 5–7 minutes AmlLatencyP95High fires. Zero errors, zero incidents, only throughput drops. Remove the flag: `Remove-Item flags\aml_slow`.

Take a dashboard screenshot at the moment of each failure: the screenshots go into the postmortems in Part F.

**What the interview will ask**

- RED and USE. RED is Rate, Errors, Duration for services. USE is Utilization, Saturation, Errors for resources. The dashboard above is RED plus queue saturation.
- Why an alert on a symptom (latency, error ratio) is better than an alert on a cause (CPU 80%): the symptom affects the customer, high CPU doesn't always.
- Prometheus's pull model: it fetches the metrics itself, so `up == 0` gives you an availability check for free. For short batch jobs there is the Pushgateway.
- High cardinality: you can't put `businessKey` or a customer ID into labels, each combination is a separate time series. Such details live in the logs (Part D).
- The external task `lockDuration` must be longer than the time it takes to process a batch. Otherwise the lock expires and another worker can pick the task up, which means double processing. That is why the payment posting step has to be idempotent.

## Part D — ELK: logs, correlation, Java stack traces

By the end of this part you use one business key to pull the whole history of a payment together in Kibana, and you read a Java stack trace as confidently as a .NET one. Metrics say something is wrong; logs say what exactly and with which payment.

### D1. Logs reach Elasticsearch

```powershell
docker compose logs filebeat --tail 20
curl.exe -s "http://localhost:9200/_cat/indices/*payments*?v"
```

An index with `payments` in its name should appear (Filebeat 8 creates a data stream, so the actual index is named `.ds-payments-...`). If there is no index: look in the Filebeat logs for `Connection refused` (Elasticsearch is still starting) or `no such file` (wrong paths in `filebeat.yml`).

### D2. Data view and Discover

Kibana (http://localhost:5601) → Stack Management → **Data Views** → Create: name `payments`, index pattern `payments-*`, timestamp `@timestamp`. Then Discover, time range Last 1 hour. Add the columns `service`, `level`, `topic`, `businessKey`, `message`.

### D3. KQL queries

| Task | KQL |
| --- | --- |
| All worker errors | `service : "payment-worker" and level : "ERROR"` |
| The history of one payment | `businessKey : "TX-XXXXXXXX"` |
| Core banking timeouts | `service : "payment-worker" and message : "core banking timeout"` |
| Problems on the posting step, except INFO | `topic : "post-transaction" and not level : "INFO"` |
| Engine exceptions | `service : "camunda" and message : "Exception"` |
| Database connection pool failures | `service : "camunda" and message : "HikariPool"` |

Save each query (Save → name): this is your set for a shift. `message` is a full-text field that you search; `level`, `topic`, `businessKey` are keyword fields that you filter and chart by.

### D4. A log dashboard

Visualize → **Lens**: (1) record count over time split by `level`; (2) errors by `topic` (bar); (3) a table of the latest ERRORs with `businessKey` and `message`. Put them on a "Payments logs" dashboard. You can't aggregate by `message`, it is a text field. That is why good logs carry an error code as a separate keyword field.

### D5. Correlation: from an incident to the logs

1. Break posting (`New-Item -ItemType File flags\core_down`) and wait for the incident in Cockpit.
2. Take the instance's business key from Cockpit (the instance information tab) and find it in Kibana.
3. You will see the whole history: `check-limits` and `aml-check` — `task completed`, then three entries `task failed ... retries left 2 / 1 / 0` 10 seconds apart.
4. Remove the flag and give the retries back (Part A5): `task completed` appears on `post-transaction`.

This is a typical L2 answer to "what happened to payment TX-...": the time of each attempt, the cause, who restarted it and when. In a bank, instead of the business key people often search by an OpenTelemetry trace ID (it is in the bank's stack) or by a correlation ID from the request header.

### D6. How to read a Java stack trace

Run `docker compose run --rm --no-deps worker python load.py 1 --no-fee` and search Kibana for `service : "camunda" and message : "PropertyNotFoundException"`. Thanks to the multiline parser the whole trace is one document.

1. The first line is the exception type and the top-level message: often a wrapper, for example `ProcessEngineException` with an `ENGINE-xxxxx` code.
2. Go down to the last `Caused by:` — that is the root cause. Here it is `PropertyNotFoundException: Cannot resolve identifier 'feeRate'`.
3. Under each `Caused by:` find the first `at ...` line from the application's code (at a bank a package like `ua.bank...`, not `org.camunda` or `org.springframework`). That is the place the developer fixes.
4. `... 42 more` means the remaining frames are the same as above; Java doesn't repeat them.

Compared with .NET: Java's `Caused by:` is .NET's `InnerException`. But in .NET `ToString()` prints the outer exception first and the inner ones after `--->` and `--- End of inner exception stack trace ---`, so the root is found in the middle of the output, not at the end.

Java exceptions an L2 engineer should recognize on sight:

| Exception | What it usually means |
| --- | --- |
| `NullPointerException` | Incomplete data arrived or a bug; L3 needs the payload and reproduction steps |
| `SQLTransientConnectionException` / `HikariPool ... Connection is not available` | The connection pool is exhausted: slow queries, a connection leak or the database is down |
| `SocketTimeoutException` / `ConnectTimeoutException` | An external system doesn't respond, or the network; check whether all requests are affected or only some |
| `OutOfMemoryError: Java heap space` | Too little heap or a leak; take a heap dump before restarting if the procedure allows |
| `OptimisticLockingException` (Camunda) | Concurrent change of an instance; the engine retries, not an incident until retries reach 0 |
| `ProcessEngineException: ENGINE-xxxxx` | An engine error; look the code up in the Camunda docs |

**What the interview will ask**

- Beats vs Logstash: Filebeat is lightweight and only ships; Logstash can do complex parsing and enrichment but is heavier. They are often chained Filebeat → Logstash → Elasticsearch.
- Structured logs (JSON with `businessKey`, `traceId`, `errorCode`) vs text: fields can be filtered and charted, text allows only full-text search.
- Personal data in logs: card numbers, IBANs and full names must not be logged, or only masked (PCI DSS, the central bank's requirements). A PAN spotted in the logs is a separate security incident.
- Elasticsearch disk space: at the flood-stage watermark (95% by default) indexes become read-only and logs stop being written. Retention is managed with ILM policies.
- ELK vs Loki: Loki indexes only labels, not the text, so it is cheaper, but text search is slower.

## Part E — Git and GitHub: find the culprit commit

By the end of this part you find the release that broke the compliance check, assess the impact with a SQL query and roll back through a PR. L2 usually doesn't write the fix, but finds "what changed" and comes to L3 with a specific commit. That cuts the analysis from hours to minutes.

### E1. A four-commit history

If `bank-lab` is not in git yet, make the first commit: `git add . ; git commit -m "Add payment lab"`. Then three commits, as in a normal sprint:

1. In `worker.py` change the text `task completed` to `task completed ok` → `git commit -am "Clarify worker log message"`.
2. Replace `worker/aml.py` with the version below → `git commit -am "Normalize counterparty names in AML scoring"`. This is the bug: the string is lower-cased, but the comparison still uses `"Offshore"`.
3. In `worker.py` change `"retryTimeout": 10000` to `15000` → `git commit -am "Increase retry timeout"`.

```python
def aml_score(counterparty: str, amount: int) -> int:
    """0..100; 70 and above sends the payment to manual compliance review."""
    cp = counterparty.strip().lower()
    if "Offshore" in cp:
        return 85
    return 10 + amount % 50
```

### E2. The incident

Roll out the "release": `docker compose up -d --build worker`, turn on the background load (`docker compose --profile traffic up -d traffic`) and wait 10 minutes. No alerts, no errors, payments go through even faster than usual. Manual review tasks have stopped appearing in Tasklist. Query B8 from Part B now returns rows: offshore payments went through without a check. At a bank this is a high-severity incident: technically everything is "green", but the regulatory risk is real.

There was an early sign here too — not a technical one but a business one: the share of payments in manual review dropped to zero. Add an alert on a sharp change in that share to the postmortem as a preventive action.

### E3. What changed

```powershell
git log --oneline --since="1 day ago"
git log --oneline -- worker/aml.py
git log -p -2 -- worker/aml.py
git log -S "Offshore" --oneline
git blame worker/aml.py
```

`git log -S` (pickaxe) finds commits where a string appeared or disappeared. `git blame` shows which commit last touched each line. Between two tagged releases, `git diff v1.4.0 v1.5.0 --stat` shows everything that changed.

### E4. git bisect

When there are many commits and it is unclear where to look, bisect finds the commit by binary search. Save the check as `check_aml.py` in the root and don't add it to git: an untracked file survives the checkouts.

```python
import sys
sys.path.insert(0, "worker")
from aml import aml_score
sys.exit(0 if aml_score("ACME Offshore Ltd", 100) >= 70 else 1)
```

```powershell
git bisect start
git bisect bad HEAD
git bisect good <hash of the "Add payment lab" commit>
git bisect run python check_aml.py
git bisect reset
```

Bisect prints `<hash> is the first bad commit` — that is "Normalize counterparty names". If Python on your machine is called `py`, use that. By hand, you do the same with `git bisect good` / `git bisect bad` at each step.

### E5. Rolling back through a PR

```powershell
git switch -c hotfix/aml-offshore
git revert <hash of the bad commit>
git push -u origin hotfix/aml-offshore
```

`revert`, not `reset`: the history is already published, and the rollback must itself be a visible commit. Open a PR on GitHub with a five-part description: Problem, Impact (the number of payments from B8), Root cause (commit and line), Fix, Verification. After the merge, rebuild the worker and make sure B8 no longer grows and tasks appear in Tasklist again. The list of business keys from B8 goes to compliance for a retrospective review.

### E6. A test so it doesn't happen again

Add `tests/test_aml.py` to the same PR:

```python
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "worker"))
from aml import aml_score

def test_offshore_goes_to_review():
    assert aml_score("ACME Offshore Ltd", 100) >= 70

def test_regular_counterparty_passes():
    assert aml_score("Kyiv Retail", 100) < 70
```

And `.github/workflows/tests.yml` in the repository root. If `bank-lab` is a subfolder of `ops-katas`, the `working-directory` line is needed; if it is a separate repository, remove the `defaults` block:

```yaml
name: tests
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: bank-lab
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: {python-version: "3.12"}
      - run: pip install pytest
      - run: pytest -q
```

In the interview, tell this story in STAR form in 2 minutes: a silent business failure with no alerts → SQL showed the scale → bisect found the commit → revert through a PR → a test and a business alert as prevention.

## Part F — Jira Service Management and Confluence

By the end of this part your Atlassian site holds the full cycle of one incident: a ticket with status updates, an L3 escalation, a change request for the fix, a runbook, a KB article and a postmortem in Confluence. Write the texts in English: it doubles as written English practice for the interview.

### F1. Site and project

Create a free Atlassian Cloud site with Jira Service Management and Confluence (the Free plan on atlassian.com). Create a service project from the **IT service management** template with the key `PAY`. The template gives you the Incident, Service request, Change and Problem types, queues and the "Time to first response" and "Time to resolution" SLAs right away. For escalations, create a second Jira project (Scrum or Kanban), `PAYDEV` — the development team's backlog.

### F2. An incident from drill G1

Create an Incident in `PAY` while the "core banking unavailable" drill is running. Summary: `Payments stuck at "Post to core banking": core banking timeouts`. Set the priority from the Impact × Urgency matrix, not by eye. Description from the template:

```text
Impact: 14 outgoing payments delayed since 10:42; no data loss, no duplicates.
Symptoms: Camunda incidents (failedExternalTask) on PostTx; alert CamundaIncidentsOpen firing since 10:45.
Investigation: Kibana `topic:"post-transaction" and level:"ERROR"` -> "core banking timeout after 5000 ms" for all attempts.
Current status: core banking team engaged (ticket CORE-123). Retries will be restored after their confirmation.
Next update: 11:30.
```

Every 30 minutes add an update comment for stakeholders (Reply to customer) and, separately, technical notes (Add internal note). Before closing, fill in the Resolution and attach the dashboard screenshot from Part C in a comment.

### F3. Escalation to L3

The limit incident (A5c) can't be fixed at L2 — create a Bug in `PAYDEV` and link it to the incident (Link issue → is caused by). A developer picks up a good bug without follow-up questions:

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

This is exactly what "working with analysts, architects, developers and QA" means: you come with evidence and a proposal, not with "something is broken".

### F4. A change request for the hotfix from Part E

A Change in `PAY`, type **Emergency**: the incident is active and can't wait for a planned CAB. Fields: Change risk, Implementation plan (build the image from the hotfix branch, roll out the worker), Backout plan (restore the previous image), Test plan (pytest + B8 = 0 for 30 minutes), links to the PR and the incident. At a bank every production deployment goes through an approved change. Emergency changes are approved after the fact or by a reduced board (ECAB).

### F5. JQL for a shift

| Why | JQL |
| --- | --- |
| Open incidents by priority | `project = PAY AND issuetype = Incident AND statusCategory != Done ORDER BY priority DESC, created ASC` |
| My unresolved | `assignee = currentUser() AND resolution = Unresolved` |
| SLA already breached | `project = PAY AND "Time to resolution" = breached()` |
| A recurring problem this month | `project = PAY AND text ~ "core banking" AND created >= startOfMonth()` |
| Changes this week | `project = PAY AND issuetype = Change AND created >= startOfWeek()` |

Save the first two as filters and put them on a Jira dashboard. Recurring incidents with the same cause are a reason to open a Problem and look for the root rather than firefight each time.

### F6. Confluence: runbook, KB, postmortem

Create a **Payments Support** space and three pages:

1. **Runbook: Camunda incidents on payment-transfer.** Sections: symptoms and alerts; links to the Grafana and Kibana dashboards; the decision table "incident type → cause → action" from A5; REST and SQL commands; when and to whom to escalate.
2. **KB: "Payment is waiting in Manual review".** A short article for the first line: how to check (B4), the normal waiting time, what to tell the customer. Connect the space to JSM as a knowledge base (Project settings → Knowledge base) so agents get suggested articles. This is a direct bridge to your work on KB articles for AI in ServiceNow.
3. **Postmortem: AML bypass for offshore counterparties (Part E).** A blameless template: Summary, Impact (number of payments and period), Timeline, Root cause (5 Whys), What went well / What went wrong, Action items with an owner and a date. Link the incident, the change and the PR to it.

**ITIL vocabulary you should be able to explain in one sentence:** incident — restore the service as fast as possible; problem — find and remove the cause of recurring incidents; known error — the cause is known and there is a workaround; change — any change to production (standard, normal, emergency); service request — a routine request, not a failure; major incident — a special procedure with a coordinator and communications; SLA — a promise to the customer, OLA — an agreement between teams inside, SLO — an internal target for a metric.

The Atlassian connector is connected in this session. Once you have done F2–F6 by hand, you can ask me to create tickets from the G drills using these templates. But in the interview it matters that you can do it yourself.

## Part G — Drills: break → find → fix → document

Nine scenarios cover the typical L2 failures in a payment BPM system. Run them with the background load on (`docker compose --profile traffic up -d traffic`) and a timer. The order is the same in each: detect → assess impact and severity → mitigate the impact → remove the cause → document. Record the time of each step in the JSM ticket.

| # | How to break it | Symptom | Where to look | How to fix | What to file |
| --- | --- | --- | --- | --- | --- |
| G1 | `New-Item -ItemType File flags\core_down` | Incidents on *Post to core banking*; WorkerErrorRatioHigh, CamundaIncidentsOpen | Cockpit, Kibana `topic:"post-transaction"`, B1 | Remove the flag, give retries back in bulk (A5a) | Incident (F2), postmortem |
| G2 | `docker compose stop worker` | WorkerDown; no incidents, the backlog grows | Prometheus /alerts, B2 | Start the worker, make sure the backlog drains | Incident, postmortem; action item "engine metrics not from the worker" |
| G3 | `New-Item -ItemType File flags\aml_slow` | AmlLatencyP95High, throughput drops, zero errors | Grafana p95, B6 | Remove the flag (in real life — the AML service owner) | Low-priority incident |
| G4 | `docker compose run --rm --no-deps worker python load.py 3 --no-fee` | failedJob on *Calculate fee* | Cockpit (stack trace), B3, Kibana `service:"camunda"` | Add `feeRate` + retries (A5b) | Bug: no input validation at the start |
| G5 | `docker compose run --rm --no-deps worker python load.py 1 --amount 2000000` | failedExternalTask on *Check limits* | Cockpit, Kibana | Cancel the instance by procedure | Bug for L3 (F3) |
| G6 | Remove `camunda:historyTimeToLive="P30D"` from the BPMN and deploy (A2) | HTTP 400 on deployment, a message about History Time To Live | The curl response, `logs/camunda/camunda.log` | Put the attribute back, redeploy | Failed change; action item "BPMN check in CI" |
| G7 | `docker compose stop postgres` | HikariPool errors in Camunda, `engine unreachable` in the worker, `pg_up` missing or 0 | Kibana, Prometheus | `docker compose start postgres`, check B1 and B7 — no payment is lost | Major incident; add a `PostgresDown` alert (`pg_up == 0`) |
| G8 | `docker compose stop filebeat` | No new records in Kibana, everything else is green | Discover (time of the latest document), `_cat/indices` | `docker compose start filebeat`; it reads the files on from where it stopped | Action item: an alert on missing logs |
| G9 | The commit from Part E | No alerts, Tasklist is empty, B8 returns rows | B8, git log / bisect | Revert through a PR, the list of payments to compliance | Incident, emergency change, postmortem |

**Addition to G7** — a new rule in `prometheus/alerts.yml` (reload after editing, see C4):

```yaml
      - alert: PostgresDown
        expr: pg_up == 0
        for: 1m
        labels: {severity: critical}
        annotations: {summary: "PostgreSQL for Camunda is down"}
```

**Sorting by what catches the failure.** After all nine, sort them into three groups: visible in Cockpit (G1, G4, G5); visible only in metrics and logs (G2, G3, G7, G8); visible only in business data (G9). G6 stands apart: it is a failed change, not a failure in a running system. This grouping is a ready answer to "how do you detect problems before the customer notices".

**Target times on the second pass:** from the alert to a clear cause — 10 minutes, to mitigation — 15 minutes. Write postmortems for G1, G2 and G9; a ticket is enough for the rest.

## Part H — On-call, banking context, interview

By the end of this part you have done two on-call shifts with random failures. You can explain a payment's path through a bank and answer 12 questions out loud in English.

### H1. On-call simulation

Save `chaos.ps1` in `bank-lab` and add `.chaos-answer.log` to `.gitignore`:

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

**Shift rules (2 hours).** The background load is on, Grafana and http://localhost:9090/alerts are open, and you are busy with something else. Run `powershell -File chaos.ps1` in a separate window and don't look at `.chaos-answer.log` until you have found the cause yourself. Protocol: acknowledge within 5 minutes (a JSM ticket), the first update within 15, then every 30 minutes. At the end of the shift write a handover note: what happened, what is open, what to watch. Then compare your diagnosis with the log and bring the stand back to normal.

**Severity matrix** (an example; the bank will have its own, ask about it in the interview):

| Severity | Example | On-call response |
| --- | --- | --- |
| Sev1 | All payments stopped (G7), a data leak, a compliance bypass (G9) | Major incident right away, call the L3 on-call and the manager |
| Sev2 | Some payments delayed (G1, G2), close to cut-off | Work from the runbook, escalate if there is no progress within 30 minutes |
| Sev3 | Degradation with no impact on money (G3), single incidents (G4, G5) | During working hours |
| Sev4 | A question, cosmetics, an access request | Service request |

Night shift rules: follow the runbook; on your own, don't make risky changes that aren't in it; escalate early rather than heroically; log every action with its time in the ticket.

### H2. A payment's path through a bank

An outgoing payment goes through the same steps as in the lab, only more of them. Initiation (mobile banking, client-bank) → validation of the details (IBAN, company registration code) and limits → financial monitoring and sanctions screening → posting in the core banking system → sending to the payment system (domestic interbank in hryvnia — the central bank's system, foreign currency — SWIFT) → confirmation → reconciliation.

| Concept | Why it matters for L2 |
| --- | --- |
| Operational day and cut-off | A payment after the cut-off goes out tomorrow. A failure 30 minutes before the cut-off is more serious than the same failure in the morning |
| Idempotency and double posting | **A timeout is not a rejection.** Core banking may have posted the payment and failed to answer in time. In a real G1, before a mass retry make sure the step is idempotent (the key is the business key), or check in core banking which payments are already posted |
| Reconciliation | Comparing BPM, core banking and the payment system at the end of the day. Discrepancies are often analysed exactly by L2 |
| Cards: authorization, clearing, reversal, chargeback | A hold on the account but no debit — a typical customer question to support |
| Financial monitoring (AML/KYC, sanctions) | Operations above a regulatory threshold are subject to mandatory monitoring. A skipped check (G9) is a regulatory risk, not just a bug |
| Banking secrecy, PCI DSS, the four-eyes principle | Production access by request and for a limited time, an audit of actions, data edits confirmed by a second person |
| Change freeze and BCP | Releases are forbidden at month-end and year-end. The bank has a continuity plan for blackouts and air-raid alerts (shelters and generators), with RPO and RTO set for each system |

### H3. A bridge from Sitecore

In the interview, link the new to the old. The PublishQueue and EventQueue in Sitecore are the same as the external task queue and the jobs table: you have already analysed stuck queues with SQL queries. Customer customizations (pipelines, processors) are the same as BPMN models from product teams: you have to tell a platform bug from a model bug. You already know Kibana and Application Insights. KB articles for AI in ServiceNow are a strong argument for the "maintain the knowledge base" requirement.

### H4. 12 questions to answer out loud

Answer in English, 1–2 minutes per question, and record yourself. You can dictate the answers to me — I will check the content and pronunciation and estimate your level.

| # | Question | What should come across |
| --- | --- | --- |
| 1 | Tell me about your L2 support experience. | 17 years of enterprise production, RCA, SQL, Azure, KB for AI; one specific case |
| 2 | Walk me through a P1 incident at 3 a.m. | Acknowledge → impact → severity → runbook → mitigate → escalate → updates → postmortem |
| 3 | A customer says their payment is stuck. How do you investigate? | Business key → Cockpit/REST → incident type → logs → decision (A5, D5) |
| 4 | failedJob vs failedExternalTask — what's the difference? | Who executes the step (the engine or the worker), where to look for the cause, how to give retries back |
| 5 | When would you NOT retry a failed step? | A data error, a business rejection, an unknown outcome of a non-idempotent posting |
| 6 | How do you detect problems before customers notice? | RED, backlog, business metrics, the three groups from Part G |
| 7 | Tell me about the hardest root cause you found. | One Sitecore story in STAR form, with numbers |
| 8 | How do you escalate to developers? | The template from F3: reproduction, evidence, impact, workaround |
| 9 | How do you use Grafana, Prometheus and ELK together? | Metrics say "what and how much", logs say "why and for whom"; you move between them by time and key |
| 10 | Which SQL would you run during an investigation? | B1, B2, B6, B8; SELECT only in production |
| 11 | Why does a bank need change management? | Risk, audit, the regulator, a backout plan; emergency change |
| 12 | How do you keep a knowledge base useful? | An article after each new incident, an owner and a review date, the ServiceNow AI experience |

Your questions at the end of the interview: which Camunda version and is there a plan to move to 8; how the on-call schedule works and how it is paid; where the line between L2 and L3 is; how many incidents a week and which are the most common.

## Camunda 8 — an introduction (optional)

In 2 hours you run Camunda 8 locally, reproduce an incident in Operate and can compare the two versions in an interview. The lab's worker code won't work on 8: it has a different API and different BPMN extensions.

1. Stop Camunda 7 to free port 8080: `docker compose stop camunda worker traffic`.
2. Download Camunda 8 Run for Windows from the link in the docs (the Documentation section). It needs OpenJDK 21+; the alternative is running it through Docker.
3. `.\c8run.exe start` (or `.\c8run.exe start --docker`). Operate opens by itself, login demo / demo. In Docker mode the ports may differ; check with `docker ps`.
4. In Camunda Desktop Modeler create a *Camunda 8* diagram: Start → an exclusive gateway with two conditions `=amount > 100` and `=amount <= 100` → two Ends. Deploy from the Modeler to the local c8run.
5. Start an instance **without** the `amount` variable. Operate shows an incident on the gateway: the condition can't be evaluated. Add the `amount` variable to the instance and press **Retry** — a full analogy of A5b.
6. Open the metrics: http://localhost:9600/actuator/prometheus. Unlike the lab on 7, the engine's Prometheus metrics are available out of the box.
7. Stop it: `.\c8run.exe stop`, and bring the lab back: `docker compose start camunda worker`.

|  | Camunda 7 | Camunda 8 |
| --- | --- | --- |
| Engine | Embedded in a Java application or Run, state in a relational database | Zeebe: a separate cluster with its own storage |
| Operations UI | Cockpit | Operate |
| Workers | Java delegate or external task (REST) | Job workers (gRPC/REST), external only |
| Expression language | JUEL `${...}` | FEEL `=...` |
| SQL diagnostics | The `ACT_*` tables (Part B) | No SQL on runtime data; Operate's data lives in Elasticsearch/OpenSearch |
| Metrics | Through the application or an exporter | A Prometheus endpoint out of the box |
| Status | CE 7.24 is the last release (October 2025); EE is supported until April 2030 | The current platform Camunda moves customers to |

## Self-check and cleanup

Tick an item when you can do it without hints.

- [ ] I bring the stand up from scratch and check all services in 15 minutes
- [ ] By business key I find a payment in Cockpit, REST, SQL and Kibana
- [ ] I explain the difference between failedJob and failedExternalTask and the action for each
- [ ] I give retries back in bulk through REST and write an annotation on the incident
- [ ] I write B1, B2, B6 and B8 from memory and translate them to Oracle
- [ ] I build a RED dashboard in Grafana and explain counter, gauge and histogram
- [ ] I explain why G2, G3 and G9 produce no incidents and which alerts catch them
- [ ] I unwind a Java stack trace to the root cause and compare it with .NET
- [ ] I find the culprit commit with `git log -S` and `git bisect run`
- [ ] I write an incident, an L3 escalation and a change request in English using templates F2–F4
- [ ] I did two on-call shifts with `chaos.ps1` and found the cause in under 10 minutes
- [ ] I explain why a posting timeout must not be retried blindly
- [ ] I answer the 12 questions from H4 out loud

**Cleanup.** Stop the stand and keep the data: `docker compose --profile traffic stop`. Remove everything including the database and indexes: `docker compose --profile traffic down -v`, then `Remove-Item -Recurse logs\*\*`. Nothing is created in the cloud except the free Atlassian site: keep it and show it in the interview together with the `ops-katas/bank-lab` repository.

## Official documentation

The Camunda 7 status and the c8run startup were checked on December 6, 2026; the rest are references for working through the parts.

| Topic | Link |
| --- | --- |
| Camunda 7 Docker and Run | [Run Camunda 7 using Docker (7.24)](https://docs.camunda.org/manual/7.24/installation/docker/) · [image on Docker Hub](https://hub.docker.com/r/camunda/camunda-bpm-platform) · [DB\_\* variables in the image repository](https://github.com/camunda-community-hub/docker-camunda-bpm-platform) |
| Camunda 7: incidents and external tasks | [Incidents](https://docs.camunda.org/manual/7.24/user-guide/process-engine/incidents/) · [External Tasks](https://docs.camunda.org/manual/7.24/user-guide/process-engine/external-tasks/) · [REST API 7.24](https://docs.camunda.org/rest/camunda-bpm-platform/7.24/) |
| Camunda 7 end of life | [Community Edition EOL announcement](https://forum.camunda.io/t/important-update-camunda-7-community-edition-end-of-life-announced/50921) · [Enterprise support extended to 2030](https://camunda.com/blog/2025/02/camunda-7-enterprise-end-of-life-extension/) |
| Camunda 8 Run | [Developer quickstart — Camunda 8 Run](https://docs.camunda.io/docs/8.8/self-managed/quickstart/developer-quickstart/c8run/) · [Troubleshooting (ports 8080, 26500, 9600)](https://docs.camunda.io/docs/self-managed/quickstart/developer-quickstart/c8run-troubleshooting/) |
| Prometheus | [Querying basics](https://prometheus.io/docs/prometheus/latest/querying/basics/) · [Alerting rules](https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/) · [Histograms](https://prometheus.io/docs/practices/histograms/) |
| Grafana | [Dashboards](https://grafana.com/docs/grafana/latest/dashboards/) · [Variables](https://grafana.com/docs/grafana/latest/dashboards/variables/) |
| Elastic | [Filebeat filestream input](https://www.elastic.co/guide/en/beats/filebeat/8.17/filebeat-input-filestream.html) · [KQL](https://www.elastic.co/guide/en/kibana/8.17/kuery-query.html) · [Elasticsearch without security in Docker](https://discuss.elastic.co/t/is-docker-compose-supported-for-a-single-node-elasticsearch-setup/313071/5) |
| Git | [git bisect](https://git-scm.com/docs/git-bisect) · [git log -S](https://git-scm.com/docs/git-log) |
| Jira and Confluence | [Jira Service Management Cloud](https://support.atlassian.com/jira-service-management-cloud/) · [JQL](https://support.atlassian.com/jira-software-cloud/docs/use-advanced-search-with-jira-query-language-jql/) |
