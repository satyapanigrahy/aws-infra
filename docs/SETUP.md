# First-time setup

Do this once. About 10 minutes, no terminal, nothing to install.

## 1. Merge the pull request

The workflows only run from the `main` branch.

## 2. AWS: create the foundation (a few clicks)

This lets GitHub use your AWS account, and creates a bucket for Terraform's notes,
an image repository and budget alerts. Cost: pennies a month.

1. On GitHub, open [`foundation/foundation.yaml`](../foundation/foundation.yaml) and download it (the **Download raw file** icon at the top right of the file).
2. Sign in to AWS and switch the region (top right) to **Asia Pacific (Mumbai) ap-south-1**.
3. Search for **CloudFormation** and open it. Click **Create stack** → **With new resources (standard)**.
4. Choose **Upload a template file**, pick the file you downloaded, click **Next**.
5. Stack name: `aws-infra-foundation`. Type your **email** for the budget alerts. Leave the rest as is. **Next**, then **Next** again.
6. At the bottom, tick **I acknowledge that AWS CloudFormation might create IAM resources with custom names**, then **Submit**.
7. Wait about 2 minutes until the status says **CREATE_COMPLETE**. Open the **Outputs** tab and copy the `AccountId` number.

If the stack fails with "already exists" for the sign-in provider, your account already has a GitHub provider. Delete the failed stack, create it again, and paste the provider's ARN (IAM → Identity providers → token.actions.githubusercontent.com) into `ExistingGitHubOidcProviderArn`.

## 3. GitHub: two settings

In the repo, **Settings**:

1. **Secrets and variables → Actions → Variables → New repository variable**: name `AWS_ACCOUNT_ID`, value the number you copied.
2. **Environments → New environment** named `sandbox`. Tick **Required reviewers** and add yourself. Under **Deployment branches and tags** choose **Selected branches and tags** and add `main`.

No passwords or keys are stored in GitHub. Everything else is derived from the account number.

## 4. Try it

Actions → **create all** → Run workflow. Read the plan in the run summary, approve
`sandbox`, and the network appears (it costs nothing). Then Actions → **destroy all**,
type `destroy-all`, approve, and watch the leftover check say it is clean.

## Good to know

- The pull request plan check is skipped until step 3.1 is done. That is expected.
- To see what is billing: AWS console → Billing → Cost Explorer, group by tag `stack`.
- To remove the foundation too: delete the stack in CloudFormation. The state bucket and the image repository are kept on purpose; delete them by hand if you want them gone.
- The repo can be private. Only you need to see the number and the roles.
