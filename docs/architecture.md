# Architecture

Everything in the AWS member account (Mumbai, `ap-south-1`) and how GitHub builds and removes it.
The diagrams are Mermaid, so GitHub draws them on this page.

## What runs, and how a request travels

```mermaid
flowchart LR
  client["Browser or any client"] -->|https| apigw

  subgraph acct["AWS member account · Mumbai"]
    apigw["API Gateway<br/>public address<br/>5 requests/sec · no login yet"]

    subgraph vpc["VPC sandbox 10.20.0.0/16"]
      subgraph pub["Public subnets (2 zones) + internet gateway"]
        task["employee-service<br/>container on Fargate<br/>port 8080 · count 0 until test image"]
      end
      cmap["Cloud Map<br/>sandbox.local"]
      subgraph priv["Private subnets (2 zones), no internet route"]
        vpclink["VPC link"]
        db[("Postgres RDS<br/>no inbound rules<br/>nothing connects yet")]
      end
    end

    ecr["ECR image shelf"]
    logs["CloudWatch logs (7 days)"]
    secret["Secrets Manager<br/>DB admin password"]
    ssm["Parameter Store /sandbox/...<br/>address book for tak"]
  end

  apigw -->|through the VPC link| vpclink
  vpclink -->|asks where it is| cmap
  vpclink -->|forwards the request| task
  task -->|registers itself| cmap
  task -->|pulls the image| ecr
  task -->|writes logs| logs
  db -.->|password kept in| secret
```

A request enters at API Gateway, crosses into the VPC on the VPC link, asks Cloud Map where
employee-service is, and reaches the container on port 8080. The container sits in a public subnet only so
it can pull its image without a NAT gateway (about $32 a month). The database is deliberately not wired to
anything yet. Every stack writes its addresses to Parameter Store under `/sandbox/...` for tak to read.

## How it gets built and removed

```mermaid
flowchart TB
  you["You: Run workflow, then Approve"] --> repo
  repo["GitHub repo aws-infra<br/>create all · destroy all · stack · test image · plan<br/>variable AWS_ACCOUNT_ID"] --> gate
  gate{{"Approval gate<br/>environment: sandbox"}} --> runner
  runner["GitHub Actions: temporary computer<br/>runs Terraform"] --> key
  key["Short-lived key (OIDC)<br/>no password stored anywhere"] -->|AWS checks repo and approval| roles

  subgraph found["FOUNDATION: made once by CloudFormation, stays"]
    state["State bucket (S3)"]
    oidc["GitHub sign-in link"]
    roles["Roles: aws-infra-plan (read-only)<br/>aws-infra-apply (admin, approval only)"]
    ecr["ECR image shelf"]
    budget["Budget alerts $20/month"]
  end

  runner -->|apply or destroy| net

  subgraph stacks["STACKS: made by Terraform, deleted by destroy-all"]
    net["1 network<br/>VPC, subnets, internet gateway"]
    ecs["2 ecs<br/>cluster, service, Cloud Map, logs"]
    dbs["2 database<br/>Postgres + admin secret"]
    api["3 apigateway<br/>public address, VPC link"]
    net --> ecs --> api
    net --> dbs
  end
```

Create order is network, then ecs and database, then apigateway. `destroy all` goes backwards, empties the ECR
image shelf, then checks that nothing from the stacks is left. The foundation stays.

## Cost while it exists

| Part | Stays after destroy-all? | Cost |
|---|---|---|
| Foundation (bucket, roles, ECR, budget) | Yes | pennies a month |
| network | No | $0 (NAT gateway off) |
| ecs + employee-service | No | $0 at 0 copies, about $9 a month at 1 copy |
| database | No | about $12 a month |
| apigateway | No | $0 idle, about $1 per million requests |

Everything running: about $21 a month, or $0.70 a day.

## Not there yet

- A login on the public address (a JWT check, Okta or Cognito). Anyone with the link can call it today.
- The link between employee-service and the database. Left out on purpose, so tak can do it with a plan and approval.
- The real employee-service image. The `test image` workflow puts a small web page in its place.
- Production extras: containers in private subnets with a NAT gateway, and a load balancer (about $50 a month).
- employee-service's own pipeline: push to dev, build the image, push to ECR, tell ECS to run the new tag.
  ECS never pulls a new image by itself.
