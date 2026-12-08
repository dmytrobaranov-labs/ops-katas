# Block 1 Lab — AKS / Kubernetes Operations & Troubleshooting

Nov 18, 2026 · Dmytro Baranov

**Status:** `AI-generated · To verify`

## Goal and setup

In 3 hours you deploy a small app to Kubernetes, break it four ways and fix it, drain a node safely, and see the AKS-specific parts in Azure. Parts A–C run locally for free; only Part D (30 min) uses Azure and costs cents.

| Part | Where | Time |
| --- | --- | --- |
| A. Deploy + HPA | local (kind) | 45 min |
| B. Break-and-fix drills | local (kind) | 60 min |
| C. Cordon / drain / PDB | local (kind) | 30 min |
| D. AKS node pools and upgrades | Azure | 30 min |
| Self-check questions | — | 15 min |

**Install first (Windows):**

```powershell
winget install --id Docker.DockerDesktop --source winget
winget install --id Kubernetes.kind --source winget
winget install --id Kubernetes.kubectl --source winget
winget install --id Microsoft.AzureCLI --source winget
```

If winget fails with `Failed when searching source: msstore` (error 0x80072ee7), the Microsoft Store source is unreachable. `--source winget` skips it. Open a new terminal after installing so the updated PATH is picked up.

Start Docker Desktop and check: `docker version`, `kind version`, `kubectl version --client`, `az version`.

**Cost safety for Part D:** in the Azure portal go to Cost Management → Budgets and create a $5 monthly budget with an email alert. Create every Azure resource in one resource group `rg-lab` and delete the whole group at the end.

**Work folder:** create `k8s-lab` and save every YAML below into it under the file name shown.

**Windows PowerShell:** commands are written for bash. Where a block uses Linux-only tools (`grep`, `tail`) or bash quoting, a PowerShell version follows it. Paste one line at a time.

## Part A — Deploy an app with config, secrets and autoscaling (45 min)

Outcome: a 3-node cluster running nginx with a ConfigMap, a Secret, resource limits and an HPA you have watched scale out.

**A1. Create a multi-node cluster.** Save as `kind-cluster.yaml`:

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
  - role: worker
  - role: worker
```

```bash
kind create cluster --name lab --config kind-cluster.yaml
kubectl get nodes -o wide
```

You should see three nodes in `Ready` status.

**A2. Namespace, ConfigMap and Secret.**

```bash
kubectl create namespace web
kubectl config set-context --current --namespace=web
kubectl create configmap web-config --from-literal=SITE_ROLE=CD --from-literal=LOG_LEVEL=Info
kubectl create secret generic web-secret --from-literal=DB_PASSWORD=ChangeMe123
kubectl get secret web-secret -o yaml   # note: base64, not encrypted
```

**A3. Deployment and Service.** Save as `web.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
        - name: web
          image: nginx:1.27
          ports:
            - containerPort: 80
          envFrom:
            - configMapRef:
                name: web-config
          env:
            - name: DB_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: web-secret
                  key: DB_PASSWORD
          resources:
            requests:
              cpu: 50m
              memory: 64Mi
            limits:
              cpu: 200m
              memory: 128Mi
          readinessProbe:
            httpGet:
              path: /
              port: 80
            periodSeconds: 5
---
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 80
```

```bash
kubectl apply -f web.yaml
kubectl get deploy,rs,pods,svc -o wide
kubectl exec deploy/web -- env | grep -E "SITE_ROLE|LOG_LEVEL|DB_PASSWORD"
kubectl port-forward svc/web 8080:80   # open http://localhost:8080, Ctrl+C to stop
```

```powershell
kubectl apply -f web.yaml
kubectl get deploy,rs,pods,svc -o wide
kubectl exec deploy/web -- env | Select-String "SITE_ROLE|LOG_LEVEL|DB_PASSWORD"
kubectl port-forward svc/web 18080:80   # open http://localhost:18080, Ctrl+C to stop (8080 may be taken by another container)
```

Check which nodes the two pods landed on (`-o wide`). You will need this in Part C.

**A4. Metrics Server.** HPA needs CPU metrics. kind uses self-signed kubelet certificates, so add one flag:

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl -n kube-system patch deployment metrics-server --type=json -p "[{\"op\":\"add\",\"path\":\"/spec/template/spec/containers/0/args/-\",\"value\":\"--kubelet-insecure-tls\"}]"
kubectl -n kube-system rollout status deploy/metrics-server
kubectl top nodes
kubectl top pods
```

```powershell
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
'[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]' | Set-Content patch.json
kubectl -n kube-system patch deployment metrics-server --type=json --patch-file=patch.json
kubectl -n kube-system rollout status deploy/metrics-server
kubectl top nodes
kubectl top pods
```

`kubectl top` may take up to a minute before it shows numbers.

**A5. HorizontalPodAutoscaler.** Save as `web-hpa.yaml`:

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: web
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: web
  minReplicas: 2
  maxReplicas: 6
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50
```

```bash
kubectl apply -f web-hpa.yaml
kubectl get hpa web --watch
```

In a second terminal, generate load:

```bash
kubectl run load --rm -it --image=busybox:1.36 --restart=Never -- /bin/sh -c "while true; do wget -q -O- http://web > /dev/null; done"
```

Within 1–2 minutes `TARGETS` rises above 50% and `REPLICAS` grows. Stop the load with Ctrl+C. Scale-down waits about 5 minutes (the default stabilization window).

**Remember for the interview:** utilization is measured against the **request**, not the limit. With no CPU request set, the HPA shows `<unknown>` and never scales.

## Part B — Break-and-fix drills (60 min)

Outcome: you can name the cause of the four most common pod failures from `kubectl` output alone, in under two minutes each.

**The triage routine.** Run it the same way every time; interviewers want to hear this order:

1. `kubectl get pods -o wide`: status, restarts, node.
2. `kubectl describe pod <pod>`: read **Events** at the bottom, plus `Last State`, `Reason` and `Exit Code`.
3. `kubectl logs <pod>` and `kubectl logs <pod> --previous`: the crashed container's last output.
4. `kubectl get events --sort-by=.lastTimestamp`: namespace-wide timeline.
5. `kubectl rollout history deploy/<name>` and `kubectl rollout undo deploy/<name>`: fastest fix if a release caused it.

Run each drill in its own deployment so `web` stays healthy. Delete the drill when done.

**B1. ImagePullBackOff** (bad image tag)

```bash
kubectl create deployment drill-image --image=nginx:9.99-doesnotexist
kubectl get pods -w        # ErrImagePull, then ImagePullBackOff
kubectl describe pod -l app=drill-image | tail -n 15
```

```powershell
kubectl create deployment drill-image --image=nginx:9.99-doesnotexist
kubectl get pods -w        # ErrImagePull, then ImagePullBackOff
kubectl describe pod -l app=drill-image | Select-Object -Last 15
```

Cause in Events: `manifest unknown` or `not found`. Other real-world causes: private registry without `imagePullSecrets`; on AKS, the cluster not attached to ACR (`az aks update --attach-acr`); a typo in the registry name. Fix:

```bash
kubectl set image deployment/drill-image nginx=nginx:1.27
kubectl delete deployment drill-image
```

**B2. OOMKilled** (memory limit too low). Save as `drill-oom.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: drill-oom
spec:
  replicas: 1
  selector:
    matchLabels:
      app: drill-oom
  template:
    metadata:
      labels:
        app: drill-oom
    spec:
      containers:
        - name: stress
          image: polinux/stress
          command: ["stress"]
          args: ["--vm", "1", "--vm-bytes", "150M", "--vm-hang", "1"]
          resources:
            requests:
              memory: 50Mi
            limits:
              memory: 100Mi
```

```bash
kubectl apply -f drill-oom.yaml
kubectl get pods -l app=drill-oom -w
kubectl describe pod -l app=drill-oom | grep -A5 "Last State"
```

```powershell
kubectl apply -f drill-oom.yaml
kubectl get pods -l app=drill-oom -w
kubectl describe pod -l app=drill-oom | Select-String "Last State" -Context 0,5
```

Expect `Reason: OOMKilled`, `Exit Code: 137`, and growing restarts that end in CrashLoopBackOff. Fix it by raising `limits.memory` to `256Mi` and re-applying, then delete the deployment. Interview point: OOMKilled is the **container** exceeding its own limit. Node memory pressure causes **eviction** instead, a different event.

**B3. CrashLoopBackOff** (the process exits)

```bash
kubectl create deployment drill-crash --image=busybox:1.36 -- /bin/sh -c "echo Missing ConnectionStrings:master; exit 1"
kubectl get pods -l app=drill-crash -w
kubectl logs -l app=drill-crash --previous
kubectl describe pod -l app=drill-crash | grep -A5 "Last State"
```

```powershell
kubectl create deployment drill-crash --image=busybox:1.36 -- /bin/sh -c "echo Missing ConnectionStrings:master; exit 1"
kubectl get pods -l app=drill-crash -w
kubectl logs -l app=drill-crash --previous
kubectl describe pod -l app=drill-crash | Select-String "Last State" -Context 0,5
```

Expect `Exit Code: 1` and a back-off delay that grows up to 5 minutes. Typical real causes: missing config or secret, wrong connection string, failing liveness probe, app can't reach a dependency at startup. Delete with `kubectl delete deployment drill-crash`.

Variant to try: a **liveness probe** pointing at a wrong port. Events then show `Liveness probe failed` and the kubelet restarts a container that was actually fine.

**B4. Pending** (no node can fit the pod)

```bash
kubectl create deployment drill-pending --image=nginx:1.27
kubectl set resources deployment drill-pending --requests=cpu=50,memory=64Mi
kubectl get pods -l app=drill-pending
kubectl describe pod -l app=drill-pending | tail -n 5
```

```powershell
kubectl create deployment drill-pending --image=nginx:1.27
kubectl set resources deployment drill-pending --requests=cpu=50,memory=64Mi
kubectl get pods -l app=drill-pending
kubectl describe pod -l app=drill-pending | Select-Object -Last 5
```

Events show `0/3 nodes are available: insufficient cpu`. Other causes: taints without tolerations (common with Windows node pools), a `nodeSelector` with no matching node, an unbound PVC. Delete with `kubectl delete deployment drill-pending`.

**Cheat sheet**

| Symptom | Where to look | Usual cause | First fix |
| --- | --- | --- | --- |
| ImagePullBackOff | describe → Events | wrong tag, no pull secret, ACR not attached | fix image or pull access |
| OOMKilled (exit 137) | describe → Last State | memory limit below real usage | raise limit, check for leak |
| CrashLoopBackOff | logs --previous | app exits: config, dependency, probe | fix config, roll back |
| Pending | describe → Events | no capacity, taint, selector, PVC | scale node pool, add toleration |

## Part C — Cordon, drain and PodDisruptionBudget (30 min)

Outcome: you take a node out of service without dropping below the minimum number of running pods. This is exactly what an AKS node-pool upgrade does for you, one node at a time.

**C1. Spread the app and protect it.** Stop any HPA from fighting the test and set 4 replicas:

```bash
kubectl delete hpa web
kubectl scale deployment web --replicas=4
kubectl get pods -l app=web -o wide
```

Save as `web-pdb.yaml`:

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: web
spec:
  minAvailable: 3
  selector:
    matchLabels:
      app: web
```

```bash
kubectl apply -f web-pdb.yaml
kubectl get pdb web    # ALLOWED DISRUPTIONS should be 1
```

**C2. Cordon.** Mark a worker unschedulable. Running pods stay where they are:

```bash
kubectl cordon lab-worker
kubectl get nodes    # STATUS: Ready,SchedulingDisabled
```

**C3. Drain.** Evict the pods. The eviction API respects the PDB, so pods leave one at a time:

```bash
kubectl drain lab-worker --ignore-daemonsets --delete-emptydir-data
kubectl get pods -l app=web -o wide -w
```

All `web` pods end up on `lab-worker2`. `--ignore-daemonsets` is needed because DaemonSet pods (kube-proxy, CNI) can't be moved off a node.

**C4. See the PDB block a drain.** Set `minAvailable: 4` in `web-pdb.yaml`, apply it, uncordon `lab-worker`, then try to drain `lab-worker2`:

```bash
kubectl apply -f web-pdb.yaml
kubectl uncordon lab-worker
kubectl drain lab-worker2 --ignore-daemonsets --timeout=60s
```

The drain keeps retrying with `Cannot evict pod as it would violate the pod's disruption budget`, then times out. This is the classic "AKS upgrade stuck" cause. Set it back to `minAvailable: 3`, re-apply, and run `kubectl uncordon lab-worker2`.

**C5. Clean up the local lab** when Parts A–C are done:

```bash
kind delete cluster --name lab
```

**Interview points**

- `cordon` stops new scheduling only. `drain` cordons, then evicts. `uncordon` reopens the node.
- A PDB with `minAvailable` equal to the replica count, or a single-replica app with `minAvailable: 1`, blocks every drain and every node upgrade.
- AKS upgrades add a surge node (`max-surge`, default one extra node, typically 10% when not set), then cordon and drain old nodes one by one, honouring PDBs.

## Part D — AKS node pools and upgrades in Azure (30 min, a few cents)

Outcome: you have created an AKS cluster, added a user node pool, checked the upgrade path, run a node-image upgrade and watched AKS cordon and drain for you. Then you delete everything.

**D1. Create the cluster** (Free tier control plane, one small system node):

```bash
az login
az group create --name rg-lab --location westeurope
az aks create --resource-group rg-lab --name aks-lab --tier free --node-count 1 --node-vm-size Standard_B2s --generate-ssh-keys
az aks get-credentials --resource-group rg-lab --name aks-lab
kubectl get nodes -o wide
```

Creation takes 5–10 minutes. If it fails on quota or VM size, try another region (`northeurope`) or size (`Standard_D2s_v3`). Look in the portal: AKS creates a second resource group `MC_rg-lab_aks-lab_westeurope` holding the VM scale sets, load balancer and disks. You don't edit that group by hand.

**D2. Add a user node pool** (system pools run cluster add-ons; user pools run your apps):

```bash
az aks nodepool add --resource-group rg-lab --cluster-name aks-lab --name userpool --mode User --node-count 1 --node-vm-size Standard_B2s
az aks nodepool list --resource-group rg-lab --cluster-name aks-lab -o table
kubectl get nodes --show-labels | grep agentpool
```

```powershell
az aks nodepool add --resource-group rg-lab --cluster-name aks-lab --name userpool --mode User --node-count 1 --node-vm-size Standard_B2s
az aks nodepool list --resource-group rg-lab --cluster-name aks-lab -o table
kubectl get nodes --show-labels | Select-String agentpool
```

Deploy the Part A `web.yaml` here and pin it to the user pool with a `nodeSelector` of `agentpool: userpool`.

**D3. Check the upgrade path:**

```bash
az aks get-upgrades --resource-group rg-lab --name aks-lab -o table
az aks nodepool get-upgrades --resource-group rg-lab --cluster-name aks-lab --nodepool-name userpool
```

Remember the order: the **control plane** is upgraded first, then each **node pool**. A node pool can't be newer than the control plane.

**D4. Watch a node-image upgrade** (patches the node OS without changing the Kubernetes version):

```bash
az aks nodepool update --resource-group rg-lab --cluster-name aks-lab --name userpool --max-surge 1
az aks nodepool upgrade --resource-group rg-lab --cluster-name aks-lab --name userpool --node-image-only --no-wait
kubectl get nodes -w
kubectl get events -A --sort-by=.lastTimestamp | grep -i -E "cordon|drain|evict"
```

```powershell
az aks nodepool update --resource-group rg-lab --cluster-name aks-lab --name userpool --max-surge 1
az aks nodepool upgrade --resource-group rg-lab --cluster-name aks-lab --name userpool --node-image-only --no-wait
kubectl get nodes -w
kubectl get events -A --sort-by=.lastTimestamp | Select-String "cordon|drain|evict"   # case-insensitive by default
```

You will see a surge node join, the old node go to `SchedulingDisabled`, its pods move, and the old node disappear. If it stalls, check PDBs first (Part C4).

**D5. Delete everything:**

```bash
az group delete --name rg-lab --yes --no-wait
```

The `MC_` group is removed with the cluster. Check the next day in Cost Management.

**Windows node pools: theory only, important for Sitecore**

Don't create one in the lab (it costs more and needs extra setup), but know these points. Sitecore XP/XM containers (CM, CD, xConnect, Identity) are Windows images.

- A Windows pool needs Azure CNI networking, a pool name of 6 characters or fewer, and is always a User pool. The system pool stays Linux.
- Steer workloads with `nodeSelector: kubernetes.io/os: windows`. Without it, Linux pods may try to land on Windows nodes and fail.
- The container's Windows build must match the node OS version (ltsc2019 vs ltsc2022). After a node OS upgrade, old images can stop starting. Check this first after a Windows pool upgrade.
- Windows images are several GB, so first pulls are slow and pods sit in `ContainerCreating` for minutes. That is not always a fault.

## Self-check questions (15 min)

Answer each one out loud in English, in 30–60 seconds, without notes. Tick it when you can.

- [ ] A pod is in CrashLoopBackOff. Walk me through your first five minutes.
- [ ] What is the difference between OOMKilled and an eviction? What does exit code 137 mean?
- [ ] A pod has been Pending for 10 minutes. What are the possible causes and how do you tell them apart?
- [ ] ImagePullBackOff on AKS after a new release. What do you check, including ACR?
- [ ] Why does my HPA show `<unknown>` for CPU?
- [ ] What is the difference between `cordon` and `drain`? Why do you need `--ignore-daemonsets`?
- [ ] An AKS node-pool upgrade has been stuck for an hour. What is the most likely cause?
- [ ] In what order do you upgrade an AKS cluster? What does max surge control?
- [ ] System vs user node pools: what runs where and why?
- [ ] What is in the `MC_` resource group? Should you change it by hand?
- [ ] Liveness vs readiness probe: what happens when each one fails?
- [ ] Why is a Kubernetes Secret not really secret? How would you use Key Vault with the CSI Secrets Store driver instead?
- [ ] Sitecore CD pods on a Windows node pool fail to start right after a node OS upgrade. What do you suspect?
- [ ] Requests vs limits: how does each affect scheduling and runtime?

## Official documentation

Links checked on 2026-11-18. Read the page for a part before or right after doing it.

**Kubernetes (Parts A–C)**

| Topic | Link |
| --- | --- |
| kind quick start, multi-node clusters | [kind.sigs.k8s.io](https://kind.sigs.k8s.io/docs/user/quick-start/) |
| Requests and limits | [Resource management for pods](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/) |
| Liveness, readiness, startup probes | [Configure probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/) |
| HPA hands-on | [HorizontalPodAutoscaler walkthrough](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/) |
| Metrics Server | [kubernetes-sigs/metrics-server](https://github.com/kubernetes-sigs/metrics-server) |
| Pod triage | [Debug pods](https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/) |
| Drain | [Safely drain a node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/) |
| PDB how-to | [Specifying a disruption budget](https://kubernetes.io/docs/tasks/run-application/configure-pdb/) |
| PDB concepts | [Disruptions](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/) |

**Azure Kubernetes Service (Part D)**

| Topic | Link |
| --- | --- |
| Create a cluster with Azure CLI | [AKS quickstart (CLI)](https://learn.microsoft.com/azure/aks/learn/quick-kubernetes-deploy-cli) |
| System and user node pools | [Create node pools](https://learn.microsoft.com/azure/aks/create-node-pools) |
| Upgrade overview, stuck/undrainable nodes | [Upgrade options for AKS](https://learn.microsoft.com/azure/aks/upgrade-cluster) |
| Kubernetes version upgrade, `get-upgrades` | [Upgrade an AKS cluster](https://learn.microsoft.com/azure/aks/upgrade-aks-cluster) |
| Node OS image upgrade | [Upgrade node images](https://learn.microsoft.com/azure/aks/node-image-upgrade) |
| Max surge, max unavailable | [Rolling node pool upgrades](https://learn.microsoft.com/azure/aks/upgrade-aks-node-pools-rolling) |
| Upgrade practices for operators | [AKS patch and upgrade guidance](https://learn.microsoft.com/azure/architecture/operator-guides/aks/aks-upgrade-practices) |
| Windows node pools | [Windows Server containers (CLI)](https://learn.microsoft.com/azure/aks/learn/quick-windows-container-deploy-cli) |
| ImagePullBackOff from ACR, `az aks check-acr` | [Can't pull images from ACR](https://learn.microsoft.com/troubleshoot/azure/azure-kubernetes/extensions/cannot-pull-image-from-acr-to-aks-cluster) |
| Registry connectivity triage | [Verify the connection to the container registry](https://learn.microsoft.com/azure/architecture/operator-guides/aks/aks-triage-container-registry) |
| Guided exercise | [Learn module: Patch and upgrade an AKS cluster](https://learn.microsoft.com/training/modules/aks-cluster-upgrades-patches/) |
