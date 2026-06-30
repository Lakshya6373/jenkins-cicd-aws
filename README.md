# Jenkins CI/CD on AWS EKS

A production-grade Jenkins deployment on EKS with declarative pipelines,
dynamic agent provisioning via Kubernetes plugin, and a sample pipeline that
builds, scans, pushes to ECR, and triggers deployment.

---

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [What You Will Learn](#what-you-will-learn)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Pipeline Stages](#pipeline-stages)
- [Dynamic Agents](#dynamic-agents)
- [Credentials Management](#credentials-management)
- [Accessing Jenkins](#accessing-jenkins)
- [Cost Estimate](#cost-estimate)
- [Destroy Everything](#destroy-everything)
- [Troubleshooting](#troubleshooting)
- [References](#references)

---

## Overview

This project deploys Jenkins on EKS as a Helm release, configured with:

- Jenkins Configuration as Code (JCasC) for reproducible setup
- Kubernetes plugin for dynamic build agents (pods spun up per build, terminated after)
- A sample multi-stage declarative pipeline (Jenkinsfile)
- Integration with AWS ECR for image push
- Trivy scan stage for container vulnerability detection
- GitOps trigger stage (updates image tag in a GitOps repo)

---

## Architecture

```
EKS Cluster (devops-lab)
│
├── Namespace: jenkins
│   ├── Jenkins Controller (StatefulSet)
│   │   ├── Runs JCasC on startup (configuration as code)
│   │   ├── Manages pipeline definitions
│   │   ├── Triggers builds on Git webhook or poll
│   │   └── PVC: 20GB (persists jobs, configs, plugins)
│   │
│   └── Dynamic Build Agents (Pods)
│       ├── Spun up per pipeline execution
│       ├── Containers: jnlp (agent), docker (build), trivy (scan)
│       └── Terminated after pipeline completes (zero idle cost)
│
├── AWS ECR
│   └── devops-lab repository (push target)
│
└── Pipeline Flow:
    Git Push -> Webhook -> Jenkins -> Build -> Scan -> Push ECR -> Update GitOps Repo
```

---

## What You Will Learn

- Deploying Jenkins on Kubernetes via Helm
- Jenkins Configuration as Code (JCasC) — no manual UI clicks for setup
- Kubernetes plugin for elastic build agents
- Declarative pipeline syntax (Jenkinsfile)
- Multi-container pod templates for build agents
- AWS ECR authentication from within a pipeline
- Security scanning with Trivy inside a pipeline
- GitOps integration (pipeline updates image tag, ArgoCD deploys)

---

## Prerequisites

- **terraform-aws-foundation** applied (EKS + ECR running)
- kubectl configured for the cluster
- Helm 3.14+ installed

---

## Quick Start

```bash
cd jenkins-cicd-aws

# Deploy Jenkins
bash scripts/deploy.sh

# Access Jenkins UI
kubectl port-forward svc/jenkins -n jenkins 8080:8080

# Get initial admin password
kubectl exec -n jenkins svc/jenkins -- cat /run/secrets/additional/chart-admin-password
```

Open http://localhost:8080. Login with `admin` and the password above.

---

## Project Structure

```
jenkins-cicd-aws/
├── terraform/
│   ├── main.tf                  # Helm release for Jenkins
│   ├── variables.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── versions.tf
│   ├── iam.tf                   # IRSA role for ECR access from Jenkins
│   └── values/
│       └── jenkins.yaml         # Helm values with JCasC config
├── pipelines/
│   ├── Jenkinsfile              # Sample declarative pipeline
│   └── pod-templates/
│       └── build-agent.yaml     # Pod template for multi-container agent
├── sample-app/
│   ├── Dockerfile               # Sample app to build
│   ├── app.py                   # Simple Python Flask app
│   └── requirements.txt
├── scripts/
│   ├── deploy.sh
│   └── destroy.sh
├── .gitignore
└── README.md
```

---

## Pipeline Stages

The sample Jenkinsfile implements a standard CI/CD pipeline:

```
Stage 1: Checkout
    Clone the source code from Git

Stage 2: Unit Test
    Run pytest inside the build agent container

Stage 3: Build Image
    docker build -t <ecr_url>:<build_number>

Stage 4: Security Scan
    trivy image --exit-code 1 --severity HIGH,CRITICAL <image>

Stage 5: Push to ECR
    aws ecr get-login-password | docker login
    docker push <ecr_url>:<build_number>

Stage 6: Update GitOps Repo
    Clone argocd-gitops repo
    Update image tag in kustomization.yaml
    Git commit and push
    (ArgoCD detects change and deploys)
```

---

## Dynamic Agents

Jenkins does NOT run builds on the controller. Instead:

1. Pipeline starts
2. Jenkins requests a new pod from Kubernetes (pod template defines containers)
3. Pod starts with containers: jnlp (agent comms), docker (for docker build), trivy (scanning)
4. Pipeline stages execute inside the pod
5. Pod is terminated after pipeline completes

This means:
- Zero cost when no builds are running
- Parallel builds get separate pods (no resource contention)
- Each build is a clean environment (no leftover state)

---

## Credentials Management

| Secret                | Storage                     | Purpose                    |
|-----------------------|-----------------------------|----------------------------|
| ECR access            | IRSA (IAM role on SA)       | Push images to ECR         |
| GitHub token          | Jenkins Credentials store   | Clone private repos        |
| GitOps repo push key  | Jenkins Credentials store   | Push image tag updates     |

IRSA (IAM Roles for Service Accounts) is used for ECR — no AWS keys stored in Jenkins.

---

## Accessing Jenkins

```bash
# Port-forward to Jenkins
kubectl port-forward svc/jenkins -n jenkins 8080:8080

# Get admin password
kubectl exec -n jenkins svc/jenkins -- cat /run/secrets/additional/chart-admin-password
```

---

## Cost Estimate

| Resource              | Cost              |
|-----------------------|-------------------|
| EKS (from foundation)| ~$72/month        |
| Jenkins PVC 20GB     | ~$2/month         |
| Build agent pods     | $0 (use node CPU) |

No additional EC2 cost — build agents run on existing EKS nodes.

---

## Destroy Everything

```bash
bash scripts/destroy.sh
```

---

## Troubleshooting

| Issue                             | Cause                         | Fix                                            |
|-----------------------------------|-------------------------------|------------------------------------------------|
| Jenkins UI unreachable            | Port-forward not active       | Re-run port-forward command                    |
| Build agent pod stuck Pending     | Node resources exhausted      | Scale node group or reduce agent resources     |
| ECR push "no credentials"        | IRSA not configured           | Verify ServiceAccount annotation has role ARN  |
| Pipeline fails at docker build    | Docker socket not mounted     | Check pod template has docker container        |
| Plugin installation hangs         | Pod has no internet access    | Verify NAT Gateway exists and routes work      |

---

## References

- [Jenkins Helm Chart](https://github.com/jenkinsci/helm-charts)
- [Jenkins Configuration as Code](https://www.jenkins.io/projects/jcasc/)
- [Kubernetes Plugin for Jenkins](https://plugins.jenkins.io/kubernetes/)
- [Declarative Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [IRSA Documentation](https://docs.aws.amazon.com/eks/latest/userguide/iam-roles-for-service-accounts.html)
