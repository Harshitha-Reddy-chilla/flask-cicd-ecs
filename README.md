# Containerized Flask App with Automated CI/CD to AWS ECS Fargate

A small Flask application, containerized with Docker, deployed to AWS ECS
Fargate behind an Application Load Balancer, with a fully automated GitHub
Actions pipeline that builds, pushes, and redeploys on every push to `main`.

## Pipeline

![CI/CD pipeline diagram](screenshots/pipeline-diagram.svg)

```
git push
   │
   ▼
GitHub Actions workflow triggers
   │
   ├─ Checkout code
   ├─ Authenticate to AWS
   ├─ Build Docker image
   ├─ Push image to Amazon ECR (tagged with commit SHA + latest)
   ├─ Tell ECS to force a new deployment
   └─ Wait until the new tasks are healthy and old ones are retired
   │
   ▼
New version live behind the Application Load Balancer
```

## What's deployed

- **Application**: Flask app with `/` and `/health` routes, containerized
  with a small multi-layer `Dockerfile`
- **Registry**: Amazon ECR, with vulnerability scanning on push and a
  lifecycle policy that auto-expires old images
- **Compute**: ECS Fargate — serverless containers, no EC2 instances to
  patch or manage
- **Networking**: a dedicated VPC with public subnets across 2 AZs (no NAT
  Gateway — Fargate tasks get their own public IP directly, which keeps
  this project cheap to run while testing)
- **Load balancing**: an ALB with health checks routing traffic to the
  running Fargate task(s)
- **CI/CD**: a GitHub Actions workflow (`.github/workflows/deploy.yml`)
  that builds, pushes, and deploys automatically on every push to `main`
- **Logging**: container stdout/stderr shipped to CloudWatch Logs

## Decisions and why

**Fargate instead of the EC2 launch type.** With Fargate, AWS manages the
underlying servers entirely — no patching, no capacity planning, no EC2
instances to keep an eye on. For a small app like this, the operational
simplicity outweighs the slightly higher per-vCPU cost compared to running
your own EC2 instances.

**Images tagged with both `latest` and the git commit SHA.** `latest` is
what ECS actually deploys, but tagging with the commit SHA too means every
image in ECR can be traced back to the exact code that produced it — useful
for debugging "which version is actually running" months later.

**A separate, narrowly-scoped IAM user for GitHub Actions**, rather than
reusing personal or admin credentials. It only has `ECRPowerUser` and
`ECS_FullAccess` — enough to do its job, nothing more. If this key were ever
compromised, the blast radius is limited to pushing images and updating one
ECS service, not full AWS account access.

**`--force-new-deployment` instead of updating the task definition
directly.** Since the task definition already points at the `latest` tag,
forcing a new deployment is enough to make ECS pull the freshly-pushed image
and roll it out — no need to register a new task definition revision for
every deploy.

**No NAT Gateway in this project's network.** Unlike the three-tier VPC
project, there's no private-subnet workload here that needs outbound
internet access without being publicly reachable — Fargate tasks with
public IPs in public subnets, protected by a security group that only
allows traffic from the ALB, is a reasonable and cheaper tradeoff for this
architecture.

## What I'd change for a real production deployment

- OIDC federation between GitHub Actions and AWS instead of long-lived
  access keys stored as secrets
- Private subnets for the Fargate tasks with a NAT Gateway, so tasks aren't
  directly internet-reachable even with a locked-down security group
- A staging environment / separate ECS service before promoting to
  production, rather than deploying straight to `main`
- Blue/green or canary deployments instead of a single rolling update
- HTTPS via ACM + a custom domain

## Running this yourself

Requires Docker, Terraform, AWS CLI, and a GitHub account.

```bash
# Build and test locally
docker build -t flask-app .
docker run -d -p 5000:5000 flask-app

# Provision AWS infrastructure
cd terraform
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with your ECR repository URL (after first apply)
terraform init
terraform apply

# Push the image manually once (subsequent pushes are automated)
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
docker tag flask-app:latest <ecr-repo-url>:latest
docker push <ecr-repo-url>:latest
```

Add `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` as GitHub repository
secrets, then every `git push` to `main` deploys automatically.

**Tear down when done:**

```bash
cd terraform
terraform destroy
```

## Cost while running

- Fargate task (0.25 vCPU / 512MB): a few cents/hour
- ALB: ~$0.0225/hr while running
- ECR storage: negligible for small images
- No NAT Gateway in this project, unlike the three-tier VPC project
