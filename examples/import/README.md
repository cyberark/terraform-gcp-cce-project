# Import example: adopt an existing Google Cloud project connection

Use this example when you want to bring an existing Google Cloud project for CCE under Terraform management. This module supports only SIA, so the resources are SIA resources. They can be:

* A project that is **already connected to CCE programmatically** (see [Add Google Cloud project programmatically](https://docs.cyberark.com/setup/latest/en/cce/gcp/gcp-add-project-manual/)).
* SIA resources you created manually, with no connection to CCE yet.

**Note**: Only programmatic connections, and resources you created manually, can be adopted. Connections created in the Connect Cloud Environments UI or using the standard CCE API workflow cannot be adopted.

The import is made up of two parts:

| File | What it is |
|------|-----------|
| `main.tf` | Contains the module call that includes `adopt_existing`, which tells the module which resources already exist and what they are called. |
| `imports.tf` | One-time `import` blocks that hand the existing resources over to the module. |

## How it works

This example uses the standard Terraform import: `import` blocks that bring existing resources into the Terraform state when you run `terraform apply`. It differs from a typical import in the following ways:

* The module does not import anything by itself. You copy `imports.tf` into your configuration, and the module requires Terraform 1.8.5 or later.
* From `adopt_existing`, the module resolves existing resource names, uses them instead of generating new ones, and outputs the import ID of every adopted resource as `import_ids`. You don't write the IDs yourself.
* Each block in `imports.tf` reads its ID from that output, and runs only when its part is adopted (its `for_each` is empty otherwise).

## Before you start

You need:

* **Terraform** >= 1.8.5, **Google Cloud credentials** (`gcloud auth application-default login`) and **Idira tenant credentials** for the Idsec Terraform Provider
* **The onboarding ID** (existing connections only): the ID given to the Google Cloud project in the Idira platform when it was connected through CCE. Find it in the Connect Cloud Environments UI, or using the CCE API.

## Import workflow

1. **Add the files to your configuration:**

    In the terraform-gcp-cce-project repo, go to the `examples/import` folder, and then:

    * Copy `imports.tf` to the root folder of your Terraform configuration.
    * From `main.tf`, add the module block (`gcp_project_cce`) and, from `variables.tf`, the variables to your configuration. If you already have a block for this module, add only the service settings and the `adopt_existing` block to it.
    * Set your values: copy the variables from `terraform.tfvars.example` to your `terraform.tfvars` and set them to your own values. If you don't have a `terraform.tfvars` file, rename a copy of the example file to `terraform.tfvars`.

    **Note**: `imports.tf` refers to the module as `gcp_project_cce`. If your module block has a different name, replace every `gcp_project_cce` in `imports.tf` with that name.

2. **Plan and review:**

    ```bash
    terraform init
    terraform plan
    ```

    Every existing resource shows **`will be imported`**. Check that the summary has `0 to destroy` and that no Google Cloud resource is replaced. Before anything is imported, `terraform plan` also runs a set of checks. See [What `terraform plan` checks](#what-terraform-plan-checks).

    Here is an example of a plan summary. The number of resources depends on the resources you adopt:

    ```
    Plan: 11 to import, 3 to add, 1 to change, 0 to destroy.
    ```

    - *to add*: `random_id`, `random_uuid` and `time_sleep` have no cloud counterpart and are always created; their values are not used for adopted resources.
    - *to change* (existing connections only): the CCE connection (`idsec_cce_gcp_project`) shows an in-place update that writes its configuration into the Terraform state. Its values are the ones it already has.

3. **Apply:**

    ```bash
    terraform apply
    ```

    If you're importing an existing connection, this converts the connection from `programmatic` to `terraform_provider` in CCE (the module sets `onboarding_type` for you when `onboarding_id` is set), after which it can be managed only through Terraform.

4. **Delete `imports.tf`.** The resources are in the Terraform state now, so the import blocks have no further effect. Run `terraform plan` once more: it should show `No changes`. Then delete the file.

5. **Keep `adopt_existing`** in the module call. The module keeps resolving the existing resource names from it; removing it makes the module generate new names and replace the resources.

## What `terraform plan` checks

Before anything is imported, `terraform plan` checks that:

- The connection is programmatic (existing connections only).
- `adopt_existing.services` includes `sia` when you import an existing connection, and `sia` is enabled in your module call (existing connections only).
- Every resource name can be resolved. See [Names that do not follow the module convention](#names-that-do-not-follow-the-module-convention).

If a check fails, `terraform plan` stops and nothing is imported.

## Other situations

### Create a single resource instead of importing it

To have the module create a single resource instead of importing it, for example a service account that is missing in Google Cloud, **delete its import block** from `imports.tf`. The module creates it under the adopted name.

> **Do not delete the import block of a resource that exists in Google Cloud.** A resource that still exists must keep its import block; otherwise creating the resource fails because the name is taken.
>
> Check the `terraform plan` output before applying. If it shows `to create` for a resource that already exists in Google Cloud, stop and restore the import block.

### Without an onboarding ID

To adopt the existing SIA resources but let the module create a **new** connection for them, omit the `onboarding_id`. CCE then has no stored names to read, so give the names through `adopt_existing.overrides.sia_suffix` (names that follow the convention) or `adopt_existing.names`The Cloud Resource Manager API is adopted only together with an onboarding, so without `onboarding_id` the `cce` import block does nothing and the module manages the API itself:
To adopt the existing SIA resources but let the module create a **new** onboarding for them, omit `onboarding_id`. CCE then has no stored names to read, so give the names through `adopt_existing.overrides.sia_suffix` (names that follow the convention) or `adopt_existing.names`. 

```hcl
  adopt_existing = {
    enabled   = true
    overrides = { sia_suffix = "0376fd42" } # idira-sia-sa-0376fd42, idira-sia-wip-0376fd42, idira_sia_role_0376fd42
  }
```

### Names that do not follow the module convention

Names are resolved in this order:

1. `adopt_existing.names`, if you set it.
2. The names CCE stored for the connection (the service account, workload identity pool and provider of SIA).
3. The module naming convention. The module takes the suffix from a stored name and builds the other names from it. For example, from the service account `idira-sia-sa-<suffix>` it builds the role `idira_sia_role_<suffix>`. You can also set the suffix with `adopt_existing.overrides.sia_suffix`.

CCE does not store the SIA custom role ID. If yours does not follow the convention, set it in `names`. If you do not, `terraform plan` fails and lists every name it cannot resolve (for example `sia.role_id`):

```hcl
  adopt_existing = {
    enabled       = true
    onboarding_id = "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
    names = {
      sia = { role_id = "my_sia_role" }
    }
  }
```

Only names are adopted as-is. Settings such as role titles, descriptions, permissions and display names are managed by the module. Where an existing resource differs, `terraform plan` shows an in-place update to the module's values.

## Cleanup

To remove a single project:

1. Delete its module block from your configuration.
2. Run `terraform plan`, and check that it destroys only the resources of that project.
3. Run `terraform apply`.

This destroys the adopted resources of that module and removes its connection from CCE, like any resource managed by the module.

> [!WARNING]
> **Do not run `terraform destroy` to remove a single project.** It destroys everything in your Terraform configuration, not only one connection.
