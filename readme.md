# DevOps Learning Platform on AWS EKS

An end-to-end DevOps portfolio project: a three-tier web application (React + Flask + PostgreSQL) that is containerised, provisioned on AWS with Terraform, and built and pushed to Amazon ECR by GitHub Actions using keyless OIDC authentication.

The application is a ** learning platform**. Users take randomised multiple-choice quizzes on DevOps topics (AWS, Docker, Kubernetes, Jenkins, Linux) and read or write Markdown wiki pages such as roadmaps, guides and useful links.

---

## Architecture

```
                    GitHub Actions (OIDC → IAM role)
                               │  build & push images
                               ▼
                         Amazon ECR (frontend, backend)
                               │
┌──────────────────────── VPC 10.0.0.0/16 (ap-south-1) ────────────────────────┐
│                                                                              │
│   EKS cluster (private subnets, managed node group t3.medium, AL2023)        │
│   ┌──────────────────────┐        ┌──────────────────────┐                   │
│   │ frontend             │  /api  │ backend              │                   │
│   │ React + Express :80  ├───────►│ Flask + Gunicorn     │                   │
│   │ (static + API proxy) │        │ :8000 (3 replicas)   │                   │
│   └──────────────────────┘        └──────────┬───────────┘                   │
│                                              │ 5432                          │
│                                   ┌──────────▼───────────┐                   │
│                                   │ Amazon RDS Postgres  │  KMS-encrypted    │
│                                   │ 16 (db.t3.medium)    │  creds in Secrets │
│                                   └──────────────────────┘  Manager          │
│   NAT gateway for outbound traffic from private subnets                      │
└──────────────────────────────────────────────────────────────────────────────┘
```

| Tier | Technology | Location |
|------|------------|----------|
| Presentation | React 18, React Router, Tailwind CSS, served by Express with `http-proxy-middleware` | [3tierapp/src/frontend](3tierapp/src/frontend) |
| Application | Flask, SQLAlchemy, Flask-Migrate (Alembic), Gunicorn | [3tierapp/src/backend](3tierapp/src/backend) |
| Data | PostgreSQL (Docker locally, Amazon RDS in AWS) | [3tierapp/infra/rds.tf](3tierapp/infra/rds.tf) |

---

## Repository layout

```
.
├── .github/workflows/buildandpush.yaml   # CI: build & push images to ECR
├── oidc/                                 # Terraform: GitHub OIDC provider + IAM role
├── eks/infra/                            # Terraform: VPC + EKS cluster
└── 3tierapp/
    ├── infra/                            # Terraform: ECR repos, RDS, KMS, Secrets Manager
    ├── k8s/                              # Kubernetes Deployments & Services
    └── src/
        ├── docker-compose.yml            # Run the full stack locally
        ├── backend/                      # Flask REST API
        └── frontend/                     # React SPA + Express server
```

---

## Infrastructure (Terraform)

Apply the stacks in this order. Each is a separate Terraform root module.

### 1. `oidc/` – GitHub Actions → AWS trust
- Creates an IAM OpenID Connect provider for `token.actions.githubusercontent.com`.
- Creates an IAM role that only this repository's branches (`repo:sakurasher/portfolio:ref:refs/heads/*`) can assume with `sts:AssumeRoleWithWebIdentity`.
- With this, CI needs no long-lived AWS access keys.

### 2. `eks/infra/` – Network and cluster
- **VPC** (`10.0.0.0/16`) from a reusable networking module ([SakuraSher/networkmodule](https://github.com/SakuraSher/networkmodule)), with public and private subnets, a single NAT gateway, and DNS support.
- **EKS** through `terraform-aws-modules/eks/aws` v21:
  - Kubernetes 1.35 on the STANDARD support policy, which avoids extended-support charges.
  - Add-ons: CoreDNS, kube-proxy and VPC-CNI.
  - A managed node group of `t3.medium` nodes on AL2023 (min 1, max 2).
  - Control plane and nodes in private subnets, with a public API endpoint for `kubectl` access.

```bash
cd eks/infra
terraform init
terraform apply -var-file=dev.tfvars
```

### 3. `3tierapp/infra/` – Application dependencies
- **ECR** repositories `frontend` and `backend`, with scan-on-push enabled.
- **RDS PostgreSQL 16**:
  - Runs in a dedicated subnet group inside the EKS VPC, which it finds by its `Name` tag.
  - Not publicly accessible.
  - Storage encrypted with a customer-managed **KMS** key with key rotation turned on.
  - Storage autoscales from 20 to 50 GB.
- **Secrets Manager** secret `db/threetier` holding the generated connection string. The password comes from `random_password`.

```bash
cd 3tierapp/infra
terraform init
terraform apply -var-file=dev.tfvars
```

---

## CI/CD – GitHub Actions

[.github/workflows/buildandpush.yaml](.github/workflows/buildandpush.yaml)

- Triggered manually (`workflow_dispatch`).
- A matrix job builds the **frontend** and **backend** images in parallel.
- Steps: check out the code, assume the AWS role through OIDC, log in to ECR, set up Docker Buildx, then build and push each image tagged with the commit SHA.

---

## Kubernetes

[3tierapp/k8s](3tierapp/k8s) contains a Deployment and a Service for each tier:

| Workload | Replicas | Port | Service type | Resources (request / limit) |
|----------|----------|------|--------------|-----------------------------|
| `backend` | 3 | 8000 | ClusterIP (`backend-service`) | 250m/64Mi → 500m/128Mi |
| `frontend` | 3 | 3000 | ClusterIP (`frontend-service`) | 250m/64Mi → 500m/128Mi |

The frontend's Express server proxies `/api/*` to the backend, using the URL in the `BACKEND_URL` environment variable. The browser therefore only talks to one origin.

```bash
aws eks update-kubeconfig --region ap-south-1 --name eksportfoliocluster
kubectl apply -f 3tierapp/k8s/
```

---

## Application features

### Quizzes
- Each topic gets a quiz of up to **15 questions**, drawn at random from the question bank.
- Answers are scored on the server, which returns the percentage and the number correct.
- A question manager lets users add single questions, or **bulk-upload from CSV**. Bulk upload validates every row and creates any missing topics.
- CSV question banks are included in [questions-answers/](3tierapp/src/backend/questions-answers) for AWS, Docker, Jenkins, Kubernetes and Linux.

### Wiki
- Create, read, update and delete Markdown pages.
- Slugs are generated automatically from titles.
- Pages can be filtered by category.

### API

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api` | Health check |
| GET / POST | `/api/topics` | List or create topics |
| PUT / DELETE | `/api/topics/<id>` | Update or delete a topic |
| GET | `/api/quiz/<topic_slug>` | Get a randomised quiz |
| POST | `/api/quiz/submit` | Submit answers, get a score |
| GET / POST | `/api/quiz/questions` | List or add questions |
| POST | `/api/quiz/questions/bulk` | Bulk-upload questions (JSON array) |
| GET / POST | `/api/wiki` | List (optional `?category=`) or create pages |
| GET | `/api/wiki/categories` | List distinct categories |
| GET / PUT / DELETE | `/api/wiki/<slug>` | Read, update or delete a page |

---

## Run locally

Requires Docker and Docker Compose.

```bash
cd 3tierapp/src
docker compose up --build
```

| Service | URL |
|---------|-----|
| Frontend | http://localhost:3000 |
| Backend API | http://localhost:8000/api |
| PostgreSQL | localhost:5432 (`postgres` / `postgres`, db `devops_learning`) |

The backend container waits for Postgres to report healthy, runs the Alembic migrations (`migrate.sh`), and then starts Gunicorn.

Load the sample question banks:

```bash
cd 3tierapp/src/backend
python bulk_upload_questions.py questions-answers/docker_questions.csv
python bulk_upload_questions.py questions-answers/kubernetes_questions.csv
```

See [3tierapp/src/backend/readme.md](3tierapp/src/backend/readme.md) for backend-only development without Docker.

---

## Skills demonstrated

- **Infrastructure as Code:**
  - Modular Terraform, including a reusable network module pinned to a commit.
  - The community EKS module.
  - Separate root modules for each concern.
- **AWS:** VPC, EKS, ECR, RDS, KMS, Secrets Manager, and IAM OIDC federation.
- **Containers and Kubernetes:**
  - Dockerfiles for both tiers and Compose for local development.
  - Deployments and Services with resource requests and limits.
- **CI/CD:** GitHub Actions with matrix builds, Buildx, and keyless OIDC authentication to AWS.
- **Application development:**
  - A Flask REST API with SQLAlchemy models and Alembic migrations.
  - A React single-page app with Tailwind styling.

## Roadmap

- Trigger the workflow on push to `main`, then deploy to EKS after the images are pushed.
- Point the Kubernetes manifests at the ECR images and inject `DATABASE_URL` from Secrets Manager (for example with External Secrets or IRSA).
- Add an ALB Ingress Controller to expose the frontend.
- Scope the CI IAM role down from `AdministratorAccess` to least privilege.
