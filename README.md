# CCE Google Cloud project connection module

This Terraform module connects a single Google Cloud project to Connect Cloud Environments (CCE) with Idira SaaS services.
CCE helps customers easily adopt Idira services and establish secure trust relationships with their GCP environments.

## Overview

This module automates the creation of the required GCP IAM resources in one project and registers the project with CCE, in a single deployment.

The module currently supports the following service:

- **SIA (Secure Infrastructure Access)** - Provides just-in-time privileged access to GCP compute instances. In GCP, this module grants SIA read-only discovery access to the project's compute instances (`compute.instances.get` and `compute.instances.list`)

SIA was previously called DPA (Dynamic Privileged Access). The name "dpa" is still used internally (the CCE service name, the `dpa_service` input of `modules/sia`, and some resource names) for backward compatibility.

## Features

- **Automated Google Cloud IAM setup**: Creates and configures a service account, custom role, and workload identity pool
- **CCE project registration**: Registers the Google Cloud project, its project number and parent organization with your Idira tenant via the `idsec_cce_gcp_project` resource
- **Security best practices**: Uses short-lived WIF tokens instead of long-lived service account keys
- **Re-runnable**: Re-running `terraform apply` with the same state and inputs makes no changes. A new state generates new resource suffixes

If no service is enabled, the module creates no resources, does not register the project with CCE, does not read the Idira tenant, and Terraform shows a warning.

## Architecture

```
terraform-gcp-cce-project (root module)
├── modules/sia                  — GCP IAM + WIF resources for SIA
├── modules/cce                  — project number and parent organization lookup
├── time_sleep.wait_for_modules  — 30-second wait for the GCP IAM resources to propagate
└── idsec_cce_gcp_project        — registers the project and SIA with CCE
```

`modules/cce` enables the Cloud Resource Manager API and calls its `v1/projects/<project_id>:getAncestry` endpoint over HTTPS to find the parent organization, also when the project is nested under folders. The machine running Terraform needs outbound HTTPS access to `cloudresourcemanager.googleapis.com`.

The 30-second wait runs after both modules and before the CCE registration. GCP IAM bindings and workload identity pools are eventually consistent, and registering before they propagate fails.

This module creates the following resources in your Google Cloud project. `<suffix>` is a random 8-character hexadecimal string generated at the first apply.

### For SIA (Secure Infrastructure Access)

- **GCP APIs enabled**: `cloudresourcemanager`, `iamcredentials`, `iam`
- **Custom IAM role**: `idira_sia_role_<suffix>` — `compute.instances.get`, `compute.instances.list`
- **Service account**: `idira-sia-sa-<suffix>`, bound to the custom role with a project IAM member binding
- **Workload identity pool**: `idira-sia-wip-<suffix>`
- **WIF Provider**: `idira-sia-provider` (AWS-backed, trusts the SIA service's AWS role)
- **WIF → SA binding**: `roles/iam.workloadIdentityUser` for the whole pool. The provider's `attribute_condition` restricts the pool to the SIA AWS role

### For CCE

- **GCP API enabled**: `cloudresourcemanager`
- **`idsec_cce_gcp_project`**: Registers the project with your Idira tenant and links the SIA resources

## Prerequisites

Before using this module, ensure you have:

1. **Idira Identity Security Platform Account**
   - API credentials (username and password, or service user and token)
   - Tenant subdomain

2. **GCP Requirements**
   - Application Default Credentials configured (`gcloud auth application-default login`)
   - A target Google Cloud project ID
   - The Google Cloud principal running Terraform must have the permissions listed in [Google Cloud required permissions](#google-cloud-required-permissions)
   - Outbound HTTPS access to `cloudresourcemanager.googleapis.com`

3. **Terraform Requirements**
   - Terraform >= 1.8.5
   - Google Provider (`hashicorp/google`) >= 5.0
   - Random Provider (`hashicorp/random`) >= 3.0
   - HTTP Provider (`hashicorp/http`) >= 3.3
   - Time Provider (`hashicorp/time`) >= 0.9.0
   - Idira idsec Provider (`cyberark/idsec`) `~> 0.16.0` (any 0.16.x release)

## Usage

### SIA Example

```hcl
terraform {
  required_version = ">= 1.8.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
    idsec = {
      source  = "cyberark/idsec"
      version = "~> 0.16.0"
    }
  }
}

provider "google" {
  project = "my-gcp-project-id"
}

provider "idsec" {
  # Configure via environment variables:
  # IDSEC_AUTH_METHOD, IDSEC_SUBDOMAIN, and either
  # IDSEC_USERNAME / IDSEC_SECRET (identity) or
  # IDSEC_SERVICE_USER / IDSEC_SERVICE_TOKEN (identity_service_user)
  # See: https://registry.terraform.io/providers/cyberark/idsec/latest/docs
}

module "cce_onboarding" {
  source     = "cyberark/cce-project/gcp"
  project_id = "my-gcp-project-id"

  sia = {
    enable = true
  }
}
```

## Service configuration

### SIA (Secure Infrastructure Access)

SIA provides just-in-time privileged access to your GCP compute instances.

```hcl
sia = {
  enable = true # Defaults to false
}
```

**Note**: The identity parameters (WIF account ID and role ARN) are fetched automatically from the Idira tenant via the `idsec_cce_gcp_identity_params` data source at apply time. If the tenant returns no SIA parameters, the plan fails with a clear error.

To offboard, set `sia = { enable = false }` and run `terraform apply`, or run `terraform destroy`.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `project_id` | ID of the Google Cloud project to connect. The SIA resources are created in this project, and it is the project registered with CCE. | `string` | n/a | yes |
| `sia` | SIA configuration. `enable` defaults to `false`. Setting `sia` to `null` is the same as omitting it. | `object({ enable = optional(bool, false) })` | `{ enable = false }` | no |

## Outputs

| Name | Description |
|------|-------------|
| `onboarding_id` | CCE onboarding ID for this Google Cloud project. Returns `null` when no service is enabled. |

## Examples

See the [examples](./examples) directory for complete, working examples:

- **[sia](./examples/sia/)** — SIA-enabled deployment

## Google Cloud required permissions

The Google Cloud principal (user or service account) running this module requires the following permissions in the target project:

```
iam.roles.create
iam.roles.delete
iam.roles.get
iam.roles.update
iam.serviceAccounts.create
iam.serviceAccounts.delete
iam.serviceAccounts.get
iam.serviceAccounts.update
iam.serviceAccounts.getIamPolicy
iam.serviceAccounts.setIamPolicy
iam.workloadIdentityPools.create
iam.workloadIdentityPools.delete
iam.workloadIdentityPools.get
iam.workloadIdentityPools.update
iam.workloadIdentityPoolProviders.create
iam.workloadIdentityPoolProviders.delete
iam.workloadIdentityPoolProviders.get
iam.workloadIdentityPoolProviders.update
resourcemanager.projects.get
resourcemanager.projects.getIamPolicy
resourcemanager.projects.setIamPolicy
serviceusage.services.enable
serviceusage.services.get
```

`resourcemanager.projects.get` is needed to look up the project and its parent organization. The `update` permissions are needed when a later apply changes an existing resource.

These permissions are covered by the built-in `roles/owner` role, or by combining `roles/iam.workloadIdentityPoolAdmin`, `roles/iam.roleAdmin`, `roles/iam.serviceAccountAdmin`, `roles/resourcemanager.projectIamAdmin`, and `roles/serviceusage.serviceUsageAdmin`.

## Security considerations

- **No long-lived keys**: Authentication is established via Workload Identity Federation using short-lived tokens — no service account keys are created or stored
- **Least Privilege**: The custom IAM role grants only `compute.instances.get` and `compute.instances.list`
- **Attribute condition**: The WIF provider enforces an `attribute_condition` that restricts access to the exact SIA AWS role ARN, preventing impersonation by other AWS principals. The WIF → SA binding covers the whole pool and relies on this condition
- **Terraform state**: The organization lookup sends a short-lived GCP access token (valid for about 1 hour) in an HTTP header, and Terraform stores it in the state. Store the state in a secured backend

## Troubleshooting

### Issue: `terraform validate` fails after `terraform init`

**Solution**: Ensure the `google` provider and the Idsec Terraform Provider are declared in your root configuration with versions compatible with the module's requirements (see [Prerequisites](#prerequisites)).

### Issue: Provider authentication errors

**Solution**: Ensure your Idsec Terraform Provider is correctly configured with valid Idira credentials. See the [provider documentation](https://registry.terraform.io/providers/cyberark/idsec/latest/docs) for all supported auth methods.

### Issue: `Failed to retrieve the parent organization ID`

**Solution**: The `modules/cce` sub-module calls the Cloud Resource Manager ancestry API. The error includes the HTTP status code and response. A `403` usually means the Google Cloud principal is missing `resourcemanager.projects.get`. Also check that the machine running Terraform can reach `cloudresourcemanager.googleapis.com`.

## Versioning

This module follows [Semantic Versioning](https://semver.org/). The current version is in the [VERSION](VERSION) file.

## Security

To report a security issue, see [SECURITY.md](SECURITY.md).

## Licensing

This repository is subject to the following licenses:
- **CyberArk Privileged Access Manager**: Licensed under the [CyberArk Software EULA](https://www.cyberark.com/EULA.pdf)
- **Terraform templates**: Licensed under the Apache License, Version 2.0 ([LICENSE](LICENSE.txt))

## Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for more details.

## Support

For issues related to this Terraform module, please open an issue in this repository.

For CCE platform support, please contact CyberArk support.

## About CyberArk

CyberArk is a global leader in **Identity Security**, providing powerful solutions for managing privileged access and securing cloud environments. Learn more at [www.cyberark.com](https://www.cyberark.com).
