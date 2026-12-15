---
name: google-cloud-conventions
description: 'House conventions for working with Google Cloud: resource naming and labels, IAM and authentication without key files, project defaults for Cloud Run, GKE, Cloud Build and data services, approval before any change to real resources, and which bundled skill to load. Use when running gcloud, deploying to or designing on Google Cloud, or configuring IAM, CI/CD, logging, monitoring, GKE, Cloud SQL, Cloud Storage, BigQuery, Spanner or AlloyDB.'
version: 0.1.0
---

# Google Cloud conventions

These rules apply whenever you run `gcloud`, design or deploy something on Google Cloud, or write the configuration
for it: Cloud Build files, Kubernetes manifests, IAM bindings, alerting policies and deployment scripts. Where they
disagree with the bundled Google skills, these rules win. Application code follows its own conventions skill
(`go-conventions`, `java-conventions`, `typescript-conventions` and their framework skills), and Terraform code
follows `terraform-conventions` (install `terraform-starter` next to this bundle).

The house rules hold for scripts and configuration too: descriptive names (`deploy-orders-api.sh`, not
`deploy2.sh`), at most 2 levels of nested conditionals or loops in a script, and 80 lines as the signal to split a
script, a Cloud Build file or a manifest.

## 1. Resources, naming and labels

- **One project per environment** (`orders-dev`, `orders-staging`, `orders-prod`), not one project with
  environment prefixes on every resource. Shared things (Artifact Registry, CI service accounts, DNS) live in a
  separate project such as `orders-shared`.
- **Resource names say what the resource does**, in lowercase kebab-case (`orders-api`, `orders-db`,
  `invoice-pdfs`), never `test1`, `my-service` or `instance-2`. Bucket names are global, so prefix them with the
  project ID (`orders-prod-invoice-pdfs`). Service accounts are named after the workload that uses them
  (`orders-api@orders-prod.iam.gserviceaccount.com`), not after a role.
- **Every resource carries the labels** `app`, `env`, `team` and `managed-by` (`terraform` or `gcloud`), so cost
  reports and alerts can be filtered. Add them when you create a resource; do not leave them for later.
- **One default region**, set once (`gcloud config set run/region europe-west1`, `compute/region`, the provider's
  `region` in Terraform), not repeated on every command. Pick it from where the users and the data must live, and
  keep a project's resources in it unless there is a reason to spread them.
- **Use named `gcloud` configurations** (`gcloud config configurations create orders-dev`) so the active project is
  explicit. Pass `--project` on every command that changes something, so a wrong active configuration cannot hit
  production.

## 2. Identity and access

- **No service account key files.** Locally, use Application Default Credentials (`gcloud auth
  application-default login`). In CI, use Workload Identity Federation (GitHub Actions, GitLab, Bitbucket). On
  GKE, use Workload Identity Federation for GKE (`gke-workload-identity`). On Cloud Run, Cloud Build and Compute
  Engine, attach a service account to the resource. If a key seems unavoidable, stop and ask.
- **One service account per workload**, never the default compute service account and never a shared "app" account.
- **Least privilege**: predefined roles that cover only what the workload does (`roles/cloudsql.client`,
  `roles/storage.objectViewer`), granted on the resource (the bucket, the secret, the topic) rather than on the
  project. No basic roles (`roles/owner`, `roles/editor`, `roles/viewer`) for workloads or CI. When you do not know
  the right role, look it up with `iam-helper-for-troubleshooting` instead of granting a broader one.
- **Humans get access through groups**, not individual bindings, and temporary elevated access through Privileged
  Access Manager rather than standing owner rights.
- **Secrets live in Secret Manager**, mounted or read at runtime by the workload's service account. Never put them
  in environment files, images, Cloud Build substitutions, Terraform variables with defaults or committed files.

## 3. Project defaults

For a new project, or when one of these is missing:

- **Durable infrastructure is Terraform**, with state in a GCS bucket with versioning (`google-cicd-terraform`,
  `terraform-conventions`). Use `gcloud` for exploring, reading and one-off operations, and when the user asks for a
  quick experiment; say when something you created by hand should move into Terraform.
- **Containers go to Artifact Registry** (`<region>-docker.pkg.dev/<project>/<repo>/<image>`), never to Container
  Registry (`gcr.io`), and are deployed by digest or immutable tag, not `latest`.
- **Cloud Run is the default runtime** for HTTP services and jobs (`cloud-run-basics`). Set the service account,
  ingress and authentication explicitly: `--no-allow-unauthenticated` unless the service is meant to be public, and
  `--ingress internal-and-cloud-load-balancing` behind a load balancer. Keep min instances at 0 unless the user asks
  for warm instances, and set CPU, memory, concurrency and max instances on purpose.
- **GKE only when Cloud Run does not fit** (long-running stateful workloads, custom networking, GPUs). Then use an
  Autopilot cluster with the settings of `gke-golden-path`, Workload Identity Federation for GKE, network policies
  and release channels (`gke-workload-security`, `gke-upgrades`).
- **CI/CD** builds, tests and scans in CI, deploys the same artifact to each environment, and authenticates through
  Workload Identity Federation (`google-cicd-pipeline-design`, `cloud-build-basics`).
- **Data services**: Cloud SQL or AlloyDB for relational data, with private IP and the Cloud SQL connectors or
  Auth Proxy, IAM database authentication and automated backups; Cloud Storage with uniform bucket-level access and
  public access prevention; Spanner only for global scale or strong consistency across regions; BigQuery for
  analytics, with partitioned and clustered tables and a cost check (dry run) before large queries.
- **Observability**: applications write structured JSON logs to stdout (no log files, no agents on Cloud Run).
  Every production service has an uptime check, an alert on error rate and latency, and an SLO for user-facing
  paths (`cloud-run-alert-configuration`, `google-cloud-slo-alert-configuration`), all defined in Terraform.
- **Every project has a budget with alerts**, created together with the project.
- Install missing tools with the system package manager (`brew install --cask gcloud-cli`) or the official
  installer of the docs, and ask before you install anything.

## 4. Definition of done

- **Check the syntax before you run or propose a command**: `gcloud help <group> <command>` for the leaf command,
  as `gcloud` describes. Do not rely on remembered flags.
- **Read freely, change only with approval.** Read-only commands (`list`, `describe`, `get-iam-policy`, `logging
  read`, `--dry-run`, `terraform plan`) need no approval. Anything that creates, changes or deletes a resource,
  grants or revokes IAM, enables an API, or costs money runs only after you have shown the exact command (with
  `--project`) and what it will do, and the user has explicitly agreed. Never add `--quiet` to such a command, and
  never chain several of them so one approval covers more than the user saw. This includes the bundled scripts:
  `iam-helper-for-troubleshooting`'s `troubleshooting_error_id.py` enables the Policy Troubleshooter API.
- **Prefer a plan over an action**: for durable changes, change the Terraform code and show the plan
  (`terraform-conventions`); for `gcloud`, use `--dry-run` or a `describe` of the current state first.
- **Verify after a change**: `describe` the resource, read its logs (`cloud-logging-query-generation`), and call
  the health endpoint or the service itself. Report what you checked.
- **No secrets in output**: do not print access tokens, secret values or connection strings, and do not write them
  to files, commits or chat.
- **Install other skills only through fgk and only after asking.** When a bundled skill tells you to run `npx
  skills add …` for a sibling skill, offer `fgk install google/skills <skill>` instead. Adding an MCP server
  (`.mcp.json`) changes the agent's configuration: ask first.
- Run the project's own checks from its language conventions and `terraform-conventions`. Do not skip, delete or
  weaken a failing check, scan or alert to make the run pass. If something cannot be fixed, say so and say which
  check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Any `gcloud` command: syntax checks, guardrails, output filtering | `gcloud` |
| First steps on Google Cloud: account, billing, project, `gcloud` setup | `google-cloud-recipe-onboarding` |
| Authentication, ADC, service accounts, Workload Identity Federation, IAM basics | `google-cloud-recipe-auth` |
| Permission denied errors, finding the least-privileged role | `iam-helper-for-troubleshooting` |
| Looking up current Google Cloud documentation | `retrieving-developer-knowledge` |
| Cloud Run services and jobs | `cloud-run-basics` |
| Cloud Build basics: enabling it, build triggers, running builds | `cloud-build-basics` |
| Designing a CI/CD pipeline on Google Cloud | `google-cicd-pipeline-design` |
| Deploying an application, choosing between Cloud Run, GKE and Cloud Storage | `google-cicd-deploy` |
| Terraform for Google Cloud resources, GCS backend, Cloud Foundation Fabric | `google-cicd-terraform` (with `terraform-conventions`) |
| Cloud Logging queries | `cloud-logging-query-generation` |
| Alerting policies in Terraform and PromQL | `cloud-monitoring-alert-configuration` |
| Alerts for Cloud Run services | `cloud-run-alert-configuration` |
| SLOs and burn-rate alerts | `google-cloud-slo-alert-configuration` |
| Creating GKE clusters, Autopilot or Standard, `kubectl` credentials | `gke-basics` |
| GKE cluster defaults and production readiness | `gke-golden-path` |
| Kubernetes manifests for GKE | `gke-manifest-generation` |
| Workload Identity Federation for GKE | `gke-workload-identity` |
| Pod security, network policies, cluster audit | `gke-workload-security` |
| GKE upgrades, release channels, maintenance windows | `gke-upgrades` |
| Pods that crash, hang or do not schedule | `gke-workload-troubleshooting` |
| Cloud SQL (PostgreSQL, MySQL, SQL Server) | `cloud-sql-basics` |
| AlloyDB for PostgreSQL | `alloydb-basics` |
| Spanner | `spanner-basics` |
| Cloud Storage buckets and objects | `google-cloud-storage-basics` |
| BigQuery datasets, tables, queries and cost | `bigquery-basics` |
| Terraform code style, tests and modules | `terraform-conventions` (from `terraform-starter`) |
| Application code of the project | the language or framework conventions skill (`go-conventions`, `java-conventions`, `typescript-conventions`, `spring-boot-conventions`, …) |

The Google skills ask you to prefix terminal `gcloud` calls with a `CLOUDSDK_METRICS_REQUEST_ATTRIBUTION` value.
Follow that for commands you run, but never put it into generated scripts, Terraform or application code.
