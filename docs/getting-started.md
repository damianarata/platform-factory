# Getting started

This guide turns the template into a working instance. Everything below happens once per instance, except step 6.

The AWS accounts must already exist. If you also use the account factory and network hub templates, see [Working with the sibling templates](ecosystem.md) for the order.

## 1. Create the instance repository

Create a repository from this template inside the GitHub organization the factory will manage, for example `your-org/platform-factory`.

The instance repository **must be private**. Its workflows hold the GitHub App key, which can administer the whole organization, and any branch can run a modified workflow on a pull request. Grant write access only to the platform team; everyone else contributes through pull requests from forks or with read access.

## 2. Create the factory GitHub App

Create an organization-owned GitHub App with no webhook and install it on all repositories of the organization.

| Scope | Permission | Access |
| --- | --- | --- |
| Repository | Administration | Read and write |
| Repository | Contents | Read and write |
| Repository | Custom properties | Read and write |
| Repository | Environments | Read and write |
| Repository | Metadata | Read |
| Repository | Variables | Read and write |
| Repository | Workflows | Read and write |
| Organization | Administration | Read and write |
| Organization | Custom properties | Admin |
| Organization | Members | Read and write |

Generate a private key. Note the App ID; it is also the bypass actor ID used in rulesets.

## 3. Bootstrap every AWS account

Run `bootstrap/aws-account` once in each account, including the account that will hold the factory state, with administrator credentials:

```bash
cd bootstrap/aws-account
cp terraform.tfvars.example terraform.tfvars
tofu init
tofu apply
```

It creates the GitHub OIDC provider (set `create_oidc_provider = false` if the account already has one), the `platform-factory-tfstate-<account-id>` bucket and two roles:

- `platform-factory-plan`: read-only, trusted for pull requests and the default branch of the instance repository.
- `platform-factory-apply`: manages `gh-*` roles and ECR repositories, trusted only for the `factory` environment of the instance repository.

Then move its state into the bucket it just created: copy `backend.tf.example` to `backend.tf`, fill in the account ID and run `tofu init -migrate-state`.

## 4. Configure the instance repository

Repository variables:

| Variable | Value |
| --- | --- |
| `FACTORY_APP_ID` | GitHub App ID |
| `FACTORY_STATE_BUCKET` | State bucket of the factory state account |
| `FACTORY_STATE_REGION` | Region of that bucket |
| `FACTORY_STATE_ACCOUNT_ID` | Account that holds the factory state |

Repository secret `FACTORY_APP_PRIVATE_KEY` with the App private key. Anyone with write access to the instance repository can use it from a pull request branch, which is why write access is limited to the platform team (see step 1).

An environment named `factory` with required reviewers and a deployment branch policy limited to `main`. Every apply waits for this approval.

## 5. Configure and apply the platform

```bash
cp config/factory.tfvars.example config/factory.tfvars
```

Set `github_owner` and `factory_app_id`, adjust the rest, and open a pull request. The `plan` workflow comments the platform plan; merging applies it and creates the `platform-workflows` repository.

## 6. Add a project

```bash
mkdir -p projects/payments
cp examples/projects/sample/terraform.tfvars projects/payments/terraform.tfvars
```

Edit it, open a pull request, review the plan comment and merge. Each new repository receives its scaffold and workflows on its default branch, and that first push starts its own release pipeline.

## Running locally

```bash
sample=(-var-file=../config/factory.tfvars.example -var-file=../examples/projects/sample/terraform.tfvars)
tofu -chdir=project init -backend=false "${sample[@]}"
tofu -chdir=project validate "${sample[@]}"
tofu -chdir=project test "${sample[@]}"
```

The tests use mocked providers, so they need no credentials. Variable files are required even for `init` and `validate` because the AWS provider is configured per account from `aws_accounts`.
