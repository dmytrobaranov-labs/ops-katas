# ops-katas

Operations and cloud labs by [Dmytro Baranov](https://www.linkedin.com/in/dmytrobaranov/): hands-on practice with cloud services, deployment, monitoring and troubleshooting.

| Folder | What's inside |
|---|---|
| [`azure/`](azure/) | Azure practice: services, deployments and scripts (Bicep / Azure CLI, Terraform, AKS) |
| [`voice/`](voice/) | Voice and telephony: Asterisk IVR, SIP/RTP tracing and incidents |
| [`support/`](support/) | L2 application support: process engines, monitoring, logs, ticketing |

Each lab lives in its own subfolder with a README: the goal, the steps, how to clean up the resources, and what I learned.

Code labs live in the sibling repository [`dev-katas`](https://github.com/dmytrobaranov-labs/dev-katas).

> ⚠️ Never commit secrets. Use `.env` files (ignored) or GitHub Actions secrets.
