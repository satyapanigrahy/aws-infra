# Decisions

**One cloud, one region.** AWS only, in Mumbai (ap-south-1). The Terraform is plain
and per stack, so other clouds can come later without touching these.

**Separate stack = separate state = separate run.** A change to the database cannot
break the network's state, and each piece can be destroyed alone. The cost is more
folders and more approvals; creating everything is one workflow.

**A small foundation that survives a destroy.** State bucket, sign-in roles, image
repository and budget alerts cost pennies and are needed to run the workflows at all.
Putting the image repository here means images are still there when you bring the
stacks back.

**The foundation is a CloudFormation template, not Terraform.** GitHub Actions cannot
start from nothing: AWS must trust it first, and something has to create that trust once.
CloudFormation is already inside AWS, so it needs no terminal and no installed tools.
It is used for this one step only; everything else is Terraform run by GitHub Actions.

**No access keys in GitHub.** One repository variable, the account number, is all GitHub holds (it is not a secret). Role names and the state bucket name are derived from it. Workflows sign in with short-lived OIDC tokens. A
read-only plan role works from pull requests and branches. The apply role works only
for jobs in the `sandbox` environment, which needs your approval and only runs from `main`.

**The apply role is AdministratorAccess.** A personal sandbox that creates networks,
databases and roles needs broad rights, and narrowing them is guesswork that breaks
runs. The safety is the approval gate and the environment's branch rule, not the policy.
Tighten it if this ever holds anything that matters.

**Apply the plan that was approved.** The plan job saves the plan file; the apply job,
after approval, applies that file. If the world changed in between, Terraform refuses.

**No NAT gateway by default.** A NAT gateway costs about $32 a month even when idle.
Compute that needs the internet runs in public subnets behind a locked-down security
group; databases sit in private subnets and need no internet. `enable_nat` switches the
production-style layout on.

**API Gateway will reach the service through Cloud Map**, not an internal load balancer
(about $16 a month). Both are possible later.

**Destroy has two guards:** the confirmation text (`destroy-all`, or the stack name),
and the approval of the `sandbox` environment for every stack. A leftover check then
lists anything tagged `layer=stack` that still exists.

**Known limit:** the approval is asked once per stack, so "create all" and "destroy
all" ask once for each stack in them.
