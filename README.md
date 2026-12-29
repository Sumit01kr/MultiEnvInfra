# MultiEnvInfra

One private, encrypted, versioned S3 bucket per environment (dev, staging, prod), deployed by GitHub Actions.

- **Pull request to `main`**: format check, validate, and a plan for each environment (shown in the run summary)
- **Merge to `main`**: apply to dev, then staging, then prod

## One-time setup

1. Push this folder as the root of a GitHub repository. The first pipeline run on `main` fails until steps 2-4 are done.

2. Get the repository's OIDC name, which includes the owner and repo IDs:

   ```sh
   gh api repos/OWNER/REPO --jq '"\(.owner.login)@\(.owner.id)/\(.name)@\(.id)"'
   ```

   Repositories created before July 15, 2026 that have not opted in to immutable subjects use plain `OWNER/REPO` instead.

3. Create the state bucket and IAM roles, using admin AWS credentials:

   ```sh
   cd bootstrap
   terraform init
   terraform apply -var='github_repo=OWNER@123/REPO@456'
   ```

   Keep `bootstrap/terraform.tfstate`; it is stored only on your machine. If the account already has a GitHub OIDC
   provider, run `terraform import` for `aws_iam_openid_connect_provider.github` first.

4. In the GitHub repository settings:
   - Add an Actions **variable** `AWS_ACCOUNT_ID` with the account ID from the bootstrap output.
   - Create environments `dev`, `staging` and `prod`. Limit each to the `main` branch, and add required reviewers to `prod`.

5. Re-run the failed workflow.

## Running locally

```sh
ENV=dev
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
terraform init -reconfigure \
  -backend-config="bucket=tfstate-multienvinfra-$ACCOUNT" \
  -backend-config="key=$ENV/terraform.tfstate"
terraform plan -var-file="envs/$ENV.tfvars"
```

Run `init -reconfigure` again whenever you switch environment, so the state and the tfvars file match.
