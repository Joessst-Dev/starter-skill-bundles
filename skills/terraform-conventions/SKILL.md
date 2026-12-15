---
name: terraform-conventions
description: 'House conventions for Terraform code: readable names, at most 2 nesting levels, blocks under 80 lines, tests in given/when/then blocks, project defaults with tflint, trivy and terraform-docs, the definition of done and which bundled skill to load for which topic. Use when writing, reviewing or refactoring Terraform configurations, modules or .tftest.hcl tests, or starting a new Terraform project.'
version: 0.1.0
---

# Terraform conventions

These rules apply to every piece of Terraform code you write or change in this project: configurations, modules
and `.tftest.hcl` tests. They take precedence over the general advice in the other bundled skills where the two
disagree. They are written for the `terraform` CLI; most of them hold for OpenTofu (`tofu`) as well.

## 1. Readable names

Name resources, data sources, variables, locals, outputs and modules in `snake_case`, after what they hold or do.
Do not use single letters or cryptic abbreviations (`a`, `x`, `tmp`, `res`, `cfg`), and do not repeat the resource
type in the name (`aws_s3_bucket.access_logs`, not `aws_s3_bucket.access_logs_bucket`).

```hcl
# bad
variable "cidr" {}

locals {
  ids = [for s in var.subnets : s.id if s.pub]
}

# good
variable "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  type        = string
}

locals {
  public_subnet_ids = [for subnet in var.subnets : subnet.id if subnet.public]
}
```

Variables carry their context (`vpc_cidr_block`, not `cidr`), lists and maps have plural names
(`subnet_ids`), and booleans say what they switch (`enable_versioning`). Short names are fine only for these
idioms, which every Terraform reader knows:

| Name | Use |
|------|-----|
| `this` | the one main resource of a module, when the module has only one resource of that type |
| `each.key`, `each.value` | inside a `for_each` resource, module or `dynamic` block |
| `count.index` | inside a `count` resource |
| `self` | in `postcondition` and provisioner blocks |
| `path.module`, `path.root` | file paths |

Iterators in `for` expressions get full names (`for subnet in var.subnets`), and so do key/value pairs
(`for zone_name, subnet in var.subnets_by_zone`), never `k, v` or `s`.

## 2. Block and expression shape

**Nesting is at most 2 levels.** A `for` expression inside a `for` expression, a `dynamic` block inside a `dynamic`
block, and a conditional inside either each add a level. When a third level would appear, move the inner part into
a `local` with a name that says what it holds.

```hcl
# bad: three levels in one expression
locals {
  firewall_rules = flatten([
    for group in var.security_groups : [
      for rule in group.rules : [
        for port in rule.ports : { group_name = group.name, cidr_block = rule.cidr_block, port = port }
      ]
    ]
  ])
}

# good: two levels each, and the inner step has a name
locals {
  group_rules = flatten([
    for group in var.security_groups : [
      for rule in group.rules : merge(rule, { group_name = group.name })
    ]
  ])

  firewall_rules = flatten([
    for rule in local.group_rules : [
      for port in rule.ports : { group_name = rule.group_name, cidr_block = rule.cidr_block, port = port }
    ]
  ])
}
```

**80 lines is a refactoring signal.** A resource, module call or `locals` block that reaches 80 lines does too
much. Split a `locals` block into several named locals, and move a group of resources that belong together into a
module. When a root module's `main.tf` grows past a few hundred lines, split it into files by concern
(`network.tf`, `database.tf`). Do not grow an existing block past 80 lines; split it first.

The other shape rules:

- **`for_each` over `count`** for several instances, keyed by a stable name, so removing one does not shift the
  others. Use `count` only to switch a single resource on or off (`count = var.enable_logging ? 1 : 0`).
- **A `moved` block for every rename** of a resource or module address, in the same change. A rename without one
  destroys and recreates the resource.
- **Checks fail early, with a message.** Validate inputs with `validation` blocks on the variable, and assumptions
  about other resources with `precondition` and `postcondition`. Do not hide them in conditionals that pick a broken
  value. `check` blocks only warn; do not use them to gate a change.
- **No provisioners** (`local-exec`, `remote-exec`) for setup work. Use the provider's resources, cloud-init or the
  machine image.

**Tests have a given, a when and a then block.** Every `run` block in a `.tftest.hcl` file is split into three
blocks, in this order, each starting with its comment on its own line and separated by a blank line:

- `# given`: the setup: `variables`, `providers` and `module` of this run.
- `# when`: exactly the `command` being tested, always written out (`command = plan` or `command = apply`).
- `# then`: the `assert` blocks or `expect_failures`, and nothing else.

```hcl
run "names_the_storage_after_the_environment" {
  # given
  variables {
    environment = "staging"
  }

  # when
  command = plan

  # then
  assert {
    condition     = output.storage_name == "acme-logs-staging"
    error_message = "The storage name does not include the environment."
  }
}

run "rejects_an_unknown_environment" {
  # given
  variables {
    environment = "qa"
  }

  # when
  command = plan

  # then
  expect_failures = [var.environment]
}
```

- Leave out `# given` when the run sets nothing up itself. Never leave out `# when` or `# then`.
- File-level `variables` and `mock_provider` blocks, and earlier setup runs, are the given of each `run`. The `run`
  still marks `# when` and `# then`, and `# given` for setup of its own.
- Unit tests use `command = plan` with `mock_provider` and live in `tests/*_unit_test.tftest.hcl`. Tests with
  `command = apply` create real resources: they live in `tests/*_integration_test.tftest.hcl`.

## 3. Project defaults

For a new project, or when one of these is missing:

- Layout: `modules/<name>/` for reusable modules, `environments/<env>/` for root modules with one state per
  environment, and `examples/<name>/` for runnable examples that are also the integration test fixtures. Details:
  `terraform-skill` and `terraform-module-library`.
- Files of each module, as in `terraform-style-guide`: `terraform.tf` (version constraints; not `versions.tf`),
  `providers.tf` (root modules only), `main.tf`, `variables.tf`, `outputs.tf`, `locals.tf`, `README.md` and `tests/`.
- Versions: root modules pin `required_version` and every provider with `~>` (`required_version = "~> 1.14"`, on
  the latest stable minor release) and commit `.terraform.lock.hcl`. Reusable modules declare minimum versions with
  `>=` and have no `provider` blocks.
- State: a remote backend with state locking, one state per environment, and the backend settings that differ per
  environment passed with `-backend-config`. Never commit state.
- Every variable has a `type` and a `description`. Secrets are `sensitive = true`, never have a default, and never
  sit in a committed `.tfvars`. Prefer ephemeral values and write-only arguments where the provider supports them,
  so the secret stays out of the state.
- A `.gitignore` with `.terraform/`, `*.tfstate`, `*.tfstate.*`, `crash.log` and the `.tfvars` files that hold
  secrets.
- A `.tflint.hcl` that enforces section 1 and the file split. Add the ruleset of your cloud provider (for example
  `tflint-ruleset-aws`) next to it.

```hcl
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

rule "terraform_naming_convention" {
  enabled = true
}

rule "terraform_documented_variables" {
  enabled = true
}

rule "terraform_documented_outputs" {
  enabled = true
}

rule "terraform_standard_module_structure" {
  enabled = true
}
```

- A `.terraform-docs.yml`, so each module's `README.md` documents its inputs and outputs:

```yaml
formatter: markdown table
recursive:
  enabled: true
  path: modules
output:
  file: README.md
  mode: inject
```

- A `.trivyignore` only when a finding is accepted, with a comment on each entry that says why.
- A `Makefile` with `fmt`, `validate`, `lint`, `scan`, `test` and `docs` targets that run the commands of section 4
  in each module and root module.
- Install missing tools with the system package manager (`brew install tflint trivy terraform-docs`), not with a
  `curl … | sh` script, and ask before you install anything.

The linters only approximate the rules in sections 1 and 2. Follow the rules even where no linter complains.

## 4. Definition of done

Before you report a change as finished, run these and fix everything they report:

```sh
terraform fmt -check -recursive
terraform init -backend=false -input=false && terraform validate   # in each module and root module
tflint --init && tflint --recursive
trivy config --exit-code 1 .
terraform test                                                     # in each module with tests/
terraform-docs --output-check .                                    # README.md inputs and outputs are current
```

Never run `terraform apply`, `terraform destroy`, `terraform import` or a `terraform state` command that changes
state against real infrastructure without the user's explicit approval, and never use `-auto-approve`. Show the
plan first (`terraform plan -out=tfplan`, or `terraform plan -destroy`) and say what it creates, changes and
destroys. Run integration tests (`command = apply`) only when the user asks for them.

Do not skip, delete or weaken a failing test, a lint rule or a scan finding to make the run pass. If something
cannot be fixed, say so and say which check is still failing.

## 5. Which skill to load

| Topic | Skill |
|-------|-------|
| Formatting, file layout, block order, HCL style | `terraform-style-guide` |
| Writing and running `.tftest.hcl` tests, mock providers | `terraform-test` |
| Designing a reusable module, module patterns for the clouds | `terraform-module-library` |
| Splitting a monolithic configuration into modules, with state migration | `refactor-module` |
| State, backends, `moved` and `removed` blocks, CI pipelines, secrets, security scans, diagnosing a failed plan | `terraform-skill` |
| Bringing existing cloud resources under Terraform (import) | `terraform-search-import` |

`terraform-skill` asks for a response contract (assumptions, risk, validation and rollback). Use it for risky
changes such as state operations, destroys, provider upgrades and production environments, not for every small
edit.
