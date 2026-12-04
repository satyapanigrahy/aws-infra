# First-time setup

Do this once. Order matters: merge the pull request first (workflows only run from
the default branch), then follow the steps.

## 1. Create the foundation (in AWS)

Open **AWS CloudShell** in the Mumbai region (ap-south-1). It is a terminal inside
the AWS console, already signed in as you.

```bash
sudo yum install -y yum-utils
sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/AL2023/hashicorp.repo
sudo yum -y install terraform

git clone https://github.com/satyapanigrahy/aws-infra
cd aws-infra/bootstrap
terraform init
terraform apply \
  -var="state_bucket_name=<a globally unique name, e.g. satya-aws-infra-state-12345>" \
  -var="budget_email=<your email>"
```

Check the plan it shows, type `yes`, and note the outputs. If your account already
has a GitHub OIDC provider, add `-var="github_oidc_provider_arn=<its arn>"`.

**Keep the foundation's own state (recommended).** CloudShell's disk is temporary:

```bash
cp backend.tf.example backend.tf
terraform init -migrate-state \
  -backend-config="bucket=<your state bucket>" -backend-config="region=ap-south-1"
```

## 2. Tell GitHub (repository variables)

In the repo: Settings → Secrets and variables → Actions → Variables, or with the GitHub CLI:

```
gh variable set AWS_REGION --body ap-south-1
gh variable set TF_STATE_BUCKET --body <state_bucket output>
gh variable set AWS_PLAN_ROLE_ARN --body <plan_role_arn output>
gh variable set AWS_APPLY_ROLE_ARN --body <apply_role_arn output>
```

No keys or secrets are stored in GitHub: workflows sign in with short-lived tokens.

## 3. Create the approval gate

Settings → Environments → **New environment** named `sandbox`:

- Required reviewers: add yourself.
- Deployment branches: **Selected branches** → `main`.

Only jobs that run in this environment can use the apply role, and they wait for your approval.

## 4. Try it

Actions → **create all** → Run workflow. Read the plan in the run summary, approve
`sandbox`, and the network appears. Then Actions → **destroy all**, type `destroy-all`,
approve, and watch the leftover check say it is clean.

## If something goes wrong

- A pull request's plan check is skipped until step 2 is done. That is expected.
- To see what is still billing: AWS console → Billing → Cost Explorer, group by tag `stack`.
- Removing the foundation too: run `terraform destroy` in `bootstrap/` (empty the state bucket first). You will lose the ability to run the workflows until you recreate it.
