# Import Example: Adopt an Existing Project Onboarding

Use this example when your Google Cloud project is **already onboarded to CCE** (for example programmatically, through the API or a script) and you want to manage it with this module from now on, **without recreating or renaming anything**.

It is made of two parts:

| File | What it is | Keep it? |
|------|-----------|----------|
| `main.tf` | The module call with `adopt_existing`, which tells the module which resources already exist and what they are called. | **Yes, permanently.** |
| `imports.tf` | One-time `import` blocks that hand the existing resources over to the module. | **No.** Delete it after the first successful `apply`. |

Works with Terraform **>= 1.8.5**; no newer Terraform is needed.

## Before you start

You need:

1. **Terraform** >= 1.8.5, **GCP credentials** (`gcloud auth application-default login`) and **CyberArk tenant credentials** for the Idsec Terraform Provider.
2. **The onboarding ID** — From the CCE console, or the idsec API.

Only programmatic onboardings can be adopted; onboardings created in the CCE console cannot.

## Steps

1. **Copy** `main.tf`, `variables.tf`, `outputs.tf` and `imports.tf` into your configuration (or add the module block from `main.tf` to your existing one). In `main.tf`, set `source = "cyberark/cce-project/gcp"`.
    If your module block is not named `gcp_project_cce`, replace `gcp_project_cce` in `imports.tf` with its name.

2. **Set your values:** From the `examples/import` folder of the terraform-gcp-cce-project module, copy the content of `terraform.tfvars.example` into the `terraform.tfvars` file of your configuration, and replace the example values with yours. If you don't have a `terraform.tfvars` file, copy `terraform.tfvars.example` to your configuration folder and rename it to `terraform.tfvars`.

3. **Plan and review:**

    ```bash
    terraform init
    terraform plan
    ```

    Every existing resource shows **`will be imported`**. Check that the summary has `0 to destroy` and that no GCP resource is replaced:

    ```
    Plan: 10 to import, 3 to add, 1 to change, 0 to destroy.
    ```

    (The onboarding and 9 SIA resources.)

    - *to add*: `random_id`, `random_uuid` and `time_sleep` have no cloud counterpart and are always created; their values are not used for adopted resources.
    - *to change*: the CCE onboarding (`idsec_cce_gcp_project`) shows an in-place update that writes its configuration into the Terraform state. Its values are the ones it already has.

4. **Apply:**

    ```bash
    terraform apply
    ```

5. **Delete `imports.tf`.** The resources are in the Terraform state now, so the import blocks have no further effect. Run `terraform plan` once more: it should show `No changes`.

6. **Keep `adopt_existing`** in the module call. The module keeps resolving the existing resource names from it; removing it makes the module generate new names and replace the resources.

> Importing the onboarding converts it from `programmatic` to `terraform_provider` in CCE as soon as you run `plan`. The module checks everything it can before that happens, and fails without importing anything when adoption cannot succeed.

## Import only part of the resources

### Per resource

To have the module create a single resource instead of importing it, for example a service account that was deleted, **delete its import block** from `imports.tf`. The module creates it under the adopted name. A resource that still exists in GCP must keep its import block; otherwise creating it fails because the name is taken.

### Without a `onboarding_id` 

To adopt the existing SIA resources but let the module create a **new** connection for them, omit `onboarding_id`. CCE then has no stored names to read, so give the names through `adopt_existing.overrides.sia_suffix` (names that follow the convention) or `adopt_existing.names`:

```hcl
  adopt_existing = {
    enabled   = true
    overrides = { sia_suffix = "0376fd42" } # idira-sia-sa-0376fd42, idira-sia-wip-0376fd42, idira_sia_role_0376fd42
  }
```

## Names that do not follow the module convention

Names are resolved in this order:

1. `adopt_existing.names`, if you set it;
2. the names CCE stored for the onboarding (the SIA service account, WIF pool and provider);
3. the module naming convention, from the resource suffix (for example `idira-sia-sa-<suffix>` gives `idira_sia_role_<suffix>`), or from `adopt_existing.overrides.sia_suffix`.

CCE does not store the SIA custom role ID. If yours does not follow the convention, set it in `names`; `plan` fails and lists every name it cannot resolve (for example `sia.role_id`):

```hcl
  adopt_existing = {
    enabled       = true
    onboarding_id = "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
    names = {
      sia = { role_id = "my_sia_role" }
    }
  }
```

Only names are adopted as-is. Settings such as role titles, descriptions, permissions and display names are managed by the module: where an existing resource differs, `plan` shows an in-place update to the module's values.

## What `plan` checks

`plan` fails, before anything is imported, when:

- the onboarding is not programmatic;
- an onboarded service is not enabled on the module, which would remove it;
- `adopt_existing.services` misses an onboarded service, or lists a service that is not enabled;
- a resource name cannot be resolved.

## How it works

The module does not import anything by itself, which keeps it compatible with Terraform 1.8. From `adopt_existing` it resolves the existing names, uses them instead of generating new ones, and outputs the import ID of every adopted resource as `import_ids`. Each block in `imports.tf` reads its ID from that output, and runs only when its part is adopted (its `for_each` is empty otherwise).

## Cleanup

```bash
terraform destroy
```

This destroys the adopted resources and removes the onboarding from CCE, like any resource managed by the module.
