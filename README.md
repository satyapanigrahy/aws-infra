# aws-infra

A personal AWS sandbox, built with Terraform and laid down by GitHub Actions. It is
made to be **brought up for an experiment and torn down afterwards**, so nothing
bills while you are not using it.

Later, [tak](https://github.com/satyapanigrahy/taksha) discovers what is here
and connects services such as employee-service to it.

## How it is organised

| Folder | What it is | Cost while it exists |
|---|---|---|
| `foundation/` | The **foundation**, created once by hand with a CloudFormation template (a few clicks in the AWS console): the Terraform state bucket, the GitHub sign-in roles, an image repository and budget alerts. It stays when you destroy everything. | pennies a month |
| `stacks/network/` | VPC with a public and a private subnet in each of 2 availability zones. Optional NAT gateway. | $0 (NAT off), about $32 a month more with NAT on |
| `stacks/ecs/` | ECS cluster on Fargate running `employee-service` (smallest size, in a public subnet, found by name through Cloud Map, no load balancer). Starts with 0 copies until an image is pushed to the image repository. | $0 at 0 copies, about $9 a month at 1 copy |
| `stacks/database/` | Postgres (RDS, smallest size) in the private subnets, admin password kept by AWS in Secrets Manager. Nothing may connect to it yet: connecting a service is a separate, deliberate step. | about $12 a month while it exists |
| `stacks/apigateway/` | The front door: an HTTP API in front of employee-service through a private link and Cloud Map. **No login yet** (request limit of 5 a second); add a JWT check before real data. | $0 idle, about $1 per million requests |

Each stack has its own Terraform state and its own run, so you can build or remove
one piece without touching the others.

## Running it

All from the **Actions** tab:

- **create all**: builds every stack in order. Each stack shows its plan, then waits for you to approve the `sandbox` environment.
- **destroy all**: type `destroy-all`. It removes the stacks in reverse order, then checks that nothing from them is left that could bill you.
- **stack**: plan, apply or destroy just one stack.
- Every pull request gets a read-only plan.

The approved plan is exactly what is applied: the apply step uses the saved plan file, not a fresh one.

## First-time setup

See [docs/SETUP.md](docs/SETUP.md). It takes about 10 minutes, with no terminal, and is needed once.

## Finding what is here (for tak)

Each stack writes its addresses to AWS Parameter Store under `/sandbox/<stack>/...`,
for example `/sandbox/network/vpc_id`. tak reads these to discover the sandbox.

## Design notes

The whole picture, with diagrams, costs and what is missing, is in [docs/architecture.md](docs/architecture.md).
See [docs/decisions.md](docs/decisions.md) for why the sandbox is built this way.
