# Example: SIA Project Connection

This example connects a single Google Cloud project to Connect Cloud Environments (CCE) with **SIA (Secure Infrastructure Access)** enabled.

## What This Example Creates

### In GCP

APIs enabled in the project:

* `cloudresourcemanager.googleapis.com`
* `iamcredentials.googleapis.com`
* `iam.googleapis.com`

**SIA:**

* Project-level custom IAM role: `idira_sia_role_<suffix>` with permissions:
  - `compute.instances.get`
  - `compute.instances.list`
* Service account: `idira-sia-sa-<suffix>`, bound to the custom role through a project-level IAM member binding
* Workload Identity pool: `idira-sia-wip-<suffix>`
* Workload Identity pool provider: `idira-sia-provider`. It is AWS-backed and trusts only the SIA service's AWS role, so SIA obtains short-lived GCP credentials (no long-lived keys)
* Workload Identity binding (`roles/iam.workloadIdentityUser`) to the service account for the whole pool. The provider's `attribute_condition` restricts the pool to the SIA AWS role

`<suffix>` is a random 8-character hexadecimal string generated at the first apply.

### In Idira

* Google Cloud project registration in CCE, using the `idsec_cce_gcp_project` resource, with the SIA service

## Prerequisites

* Terraform >= 1.8.5
* GCP credentials configured via Application Default Credentials (`gcloud auth application-default login`)
* Outbound HTTPS access to `cloudresourcemanager.googleapis.com` from the machine running Terraform
* An Idira tenant with SIA activated, and credentials for the Idsec Terraform Provider
* The principal running Terraform needs the permissions listed in [Google Cloud required permissions](../../README.md#google-cloud-required-permissions) in the root README

## Usage

1. Configure the Idsec Terraform Provider with your Idira tenant credentials. See the [provider documentation](https://registry.terraform.io/providers/cyberark/idsec/latest/docs).

    ```bash
    export IDSEC_AUTH_METHOD="identity"
    export IDSEC_SUBDOMAIN="your-tenant-subdomain"
    export IDSEC_USERNAME="user@cyberark.cloud"
    export IDSEC_SECRET='your-password'
    ```

    Or, for a service user:

    ```bash
    export IDSEC_AUTH_METHOD="identity_service_user"
    export IDSEC_SUBDOMAIN="your-tenant-subdomain"
    export IDSEC_SERVICE_USER="service-user@cyberark.cloud"
    export IDSEC_SERVICE_TOKEN='your-service-token'
    ```

2. **Set your values:** In the `examples/basic` folder of the terraform-gcp-cce-project module, copy the content of `terraform.tfvars.example` into the `terraform.tfvars` file of your configuration. If you don't have a `terraform.tfvars` file, copy `terraform.tfvars.example` to your configuration folder and rename it to `terraform.tfvars`. Then set `project_id` to the ID of the project to connect.

3. Run:

    ```bash
    terraform init
    terraform plan
    terraform apply
    ```

## Example Output

```
Outputs:

onboarding_id = "<CCE onboarding ID>"
```

## Offboard

To offboard the project, set `sia = { enable = false }` in `main.tf` and run `terraform apply`, or run `terraform destroy`. Both remove the SIA resources and the CCE registration.

Some things remain after offboarding:

* The project APIs stay enabled (`disable_on_destroy = false`)
* GCP soft-deletes the custom role and the Workload Identity pool. The role can be undeleted for 7 days and the pool for 30 days, and their IDs can't be reused until GCP deletes them permanently (up to 37 days for the role). A new apply generates a new suffix, so this doesn't block reconnecting

## Next Steps

* Review the [main module documentation](../../README.md) for all configuration options
