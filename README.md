# ☁️ Azure **API Management API** Terraform Module

> Provisions an API within an API Management service — HTTPS-only and subscription-required by default — together with its diagnostics, policies, releases, schemas, tags, tag descriptions, and version sets. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.12.0-7B42BC?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure&logoColor=white)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-composite-8957E5)](#)
[![Resources](https://img.shields.io/badge/resources-8-2E7D32)](#)

---

## 🧩 Overview

This module manages an API and the records that share its lifecycle inside an API Management service:

- 🌐 The **API** (`azurerm_api_management_api`) — the keystone, exposed on HTTPS only by default and requiring a subscription key.
- 📊 **Diagnostics** (`..._api_diagnostic`) — per-API logging to a logger, keyed by name.
- 📜 **Policies** (`..._api_policy`) — inbound/outbound policy XML, keyed by name.
- 🚀 **Releases** (`..._api_release`) — promote a revision to current.
- 🧬 **Schemas** (`..._api_schema`) — OpenAPI/Swagger/WSDL schema documents.
- 🏷️ **Tags** and **tag descriptions** (`..._api_tag`, `..._api_tag_description`) — API Management tags and their docs.
- 🔢 **Version sets** (`..._api_version_set`) — group multiple API versions.

> 💡 **Why it matters:** An APIM API is the public contract for a backend, so its exposure defaults matter. This module ships the API HTTPS-only with a subscription key required, constrains the import/versioning/diagnostic enums so a typo fails at plan, and works around the provider's reserved-name trap (`version` → `api_version`) — so the safe, valid API is what you get from the empty call.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your
support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
  apim["terraform-azurerm-<br/>api-management"]
  logger["terraform-azurerm-<br/>api-management-logger"]
  gs["terraform-azurerm-<br/>api-management-global-schema"]
  api["terraform-azurerm-<br/>api-management-api"]
  op["terraform-azurerm-<br/>api-management-api-operation"]
  prod["terraform-azurerm-<br/>api-management-product"]

  apim -->|"name (api_management_name)"| api
  apim -->|"name (api_management_name)"| logger
  apim -->|"name (api_management_name)"| gs
  logger -->|"id (diagnostics api_management_logger_id)"| api
  gs -->|"schema_id, retyped into an operation representation"| op
  api -->|"id / api_name"| op
  api -->|"id"| prod

  classDef me fill:#0078D4,stroke:#004578,color:#ffffff;
  classDef target fill:#004578,stroke:#002d4d,color:#ffffff;
  classDef sib fill:#eef3f8,stroke:#b8c4d0,color:#1b1b1b;
  class api me;
  class apim target;
  class logger,gs,op,prod sib;
```

The API belongs to a parent API Management service (consumed by `api_management_name`). Downstream siblings — operations, products — reference this API by `id` / `api_name`.

## 🧬 What this module builds

```mermaid
flowchart TD
  core["name · api_management_name · revision<br/>protocols=[https] · subscription_required=true"]
  this["azurerm_api_management_api.this"]
  diag["diagnostic (for_each)"]
  pol["policy (for_each)"]
  rel["release (for_each)"]
  sch["schema (for_each)"]
  tag["tag (for_each)"]
  td["tag_description (for_each)"]
  vs["version_set (for_each)"]

  core --> this
  this --> diag
  this --> pol
  this --> rel
  this --> sch
  this --> tag
  tag --> td
  this --> vs

  classDef me fill:#0078D4,stroke:#004578,color:#ffffff;
  classDef child fill:#eef3f8,stroke:#b8c4d0,color:#1b1b1b;
  class this me;
  class diag,pol,rel,sch,tag,td,vs child;
```

**Resource inventory**

| Resource | Count | Role |
|---|---|---|
| `azurerm_api_management_api.this` | 1 | The API (keystone). |
| `azurerm_api_management_api_diagnostic.diagnostic` | 0..N | Per-API diagnostics. |
| `azurerm_api_management_api_policy.policy` | 0..N | API policies. |
| `azurerm_api_management_api_release.release` | 0..N | API releases. |
| `azurerm_api_management_api_schema.schema` | 0..N | API schemas. |
| `azurerm_api_management_api_tag.tag` | 0..N | API Management tags. |
| `azurerm_api_management_api_tag_description.tag_description` | 0..N | Tag descriptions. |
| `azurerm_api_management_api_version_set.version_set` | 0..N | API version sets. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| Provider | `hashicorp/azurerm ~> 4.0` |
| Provider block | **None in this module** — the caller configures `provider "azurerm" { features {} }`, auth, subscription, and region. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`name`, `resource_group_name`, `api_management_name`, and `revision` are force-new.** Each distinct revision is a separately managed copy of the API.
- 🚫 **No Azure resource `tags`.** The API resource has no `tags`; API Management tags are the `api_tags` child collection. The universal tail is `timeouts` only.
- ⚠️ **`version` is exposed as `api_version`** — `version` is a reserved module input name in Terraform.
- 🔑 **`protocols` defaults to `["https"]`** and **`subscription_required` defaults to `true`** — the locked-down posture.
- 🧩 **`import.content_format` and `version_sets[*].versioning_scheme` are closed enums** validated at plan.
- 🔗 **`tag_descriptions` reference `api_tags`** via `api_tag_key`, so tags are created before their descriptions.

## 🔑 Required Azure RBAC Roles / Permissions

- **Contributor** on the resource group / API Management service (or a least-privilege custom role granting write on `Microsoft.ApiManagement/service/apis/*`).
- **Least privilege:** scope the role to the API Management service's resource group where possible.

## Azure Prerequisites

- An existing **API Management service** (from the `terraform-azurerm-api-management` module) whose `name` is passed as `api_management_name`.
- An existing **resource group** — this module does not create it.
- For diagnostics: an API Management **logger** on the same instance, created by the `terraform-azurerm-api-management-logger` module, whose `id` output is passed as `api_management_logger_id`.
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription.

## 📁 Module Structure

```text
terraform-azurerm-api-management-api/
├── providers.tf     # terraform{} block: required_version + azurerm ~> 4.0 pin (no provider block)
├── variables.tf     # keystone inputs + 6 optional nested blocks + 7 child maps; timeouts tail
├── main.tf          # azurerm_api_management_api.this + dynamic blocks + 7 for_each children
├── outputs.tf       # id first, then name/is_current/is_online, then child id maps
├── README.md        # this document
├── SCOPE.md         # the cross-module contract
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider, auth, subscription, and the mandatory features {} block.
provider "azurerm" {
  features {}
}

module "orders_api" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"

  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"
  # protocols defaults to ["https"]; subscription_required defaults to true
}
```

> ℹ️ Pin the module by immutable tag (`?ref=v1.0.0`), never a branch.

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` (its `name`) |
| `api_management_name` | `string` | `terraform-azurerm-api-management` (its `name`) |
| `diagnostics[*].api_management_logger_id` | `string` | `terraform-azurerm-api-management-logger` output `id` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | The API Resource ID (emitted first). | operations, products, policies |
| `name` | The API name / identifier. | sibling child resources |
| `is_current` / `is_online` | Revision/gateway status. | monitoring |
| `api_management_api_*_ids` | Maps of each child collection's key → Resource ID. | downstream |

## 📚 Example Library

<details><summary><strong>1 · Minimal call (HTTPS-only, subscription required)</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"
}
```

> 🔒 `protocols = ["https"]` and `subscription_required = true` are the defaults — no extra input needed for the safe posture.
</details>

<details><summary><strong>2 · Import an OpenAPI definition</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "petstore"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Petstore API"
  path                = "petstore"

  import = {
    content_format = "openapi-link"
    content_value  = "https://raw.githubusercontent.com/OAI/OpenAPI-Specification/main/examples/v3.0/petstore.yaml"
  }
}
```

> 🔴 **`display_name` is still required when importing, and an earlier version of this page said otherwise.** The operations do come from the definition, but the provider refuses the plan without a display name — *"`display_name`, `protocols` are required when `source_api_id` is not set"*. The exemption is `source_api_id` (cloning an API that already exists), **not** `import` (loading a specification into a new one). Eleven examples on this page omitted it and could not plan.
</details>

<details><summary><strong>3 · Import a SOAP/WSDL API</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "legacy-soap"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Legacy SOAP API"
  path                = "legacy"
  api_type            = "soap"

  import = {
    content_format = "wsdl-link"
    content_value  = "https://example.com/service?wsdl"
    wsdl_selector = {
      endpoint_name = "OrdersSoap"
      service_name  = "OrdersService"
    }
  }
}
```
</details>

<details><summary><strong>4 · Allow HTTP (explicit opt-out)</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"
  protocols           = ["http", "https"] # ⚠️ re-enables plaintext HTTP
}
```

> ⚠️ Adding `"http"` exposes the API over plaintext — keep it HTTPS-only unless a legacy client requires HTTP.
</details>

<details><summary><strong>5 · Open API (no subscription key)</strong></summary>

```hcl
module "api" {
  source                = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                  = "public-status"
  resource_group_name   = "rg-apim-eastus"
  api_management_name   = module.apim.name
  display_name        = "Public Status API"
  path                  = "status"
  subscription_required = false # deliberately open, no key required
}
```
</details>

<details><summary><strong>6 · API policy (rate limiting)</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"

  policies = {
    main = {
      xml_content = <<-XML
        <policies>
          <inbound>
            <rate-limit calls="100" renewal-period="60" />
            <base />
          </inbound>
        </policies>
      XML
    }
  }
}
```
</details>

<details><summary><strong>7 · Diagnostics to Application Insights</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"

  diagnostics = {
    appinsights = {
      identifier               = "applicationinsights"
      api_management_logger_id = var.apim_logger_id
      sampling_percentage      = 100
      verbosity                = "information"
      log_client_ip            = true
    }
  }
}
```

> 🔒 `verbosity`, `http_correlation_protocol`, and `operation_name_format` are validated enums — an invalid value fails at plan.
</details>

<details><summary><strong>8 · Schema (OpenAPI components)</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"

  schemas = {
    orders = {
      schema_id    = "orders-components"
      content_type = "application/vnd.oai.openapi.components+json"
      components   = file("${path.module}/schemas/orders-components.json")
    }
  }
}
```
</details>

<details><summary><strong>9 · Tags and tag descriptions</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"

  api_tags = {
    public = { name = "public" }
  }

  tag_descriptions = {
    public = {
      api_tag_key                = "public"      # references the api_tags key above
      description                = "Publicly documented endpoints."
      external_documentation_url = "https://docs.contoso.com/orders"
    }
  }
}
```

> 💡 `api_tag_key` wires the description to the tag created in the same module — the module orders the tag before its description automatically.
</details>

<details><summary><strong>10 · Version set + versioned API</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders-v2"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  path                = "orders"
  api_version         = "v2" # exposed as api_version (version is reserved)

  version_sets = {
    orders = {
      name              = "orders-versions"
      display_name      = "Orders API versions"
      versioning_scheme = "Segment"
    }
  }
}
```

> ℹ️ `versioning_scheme` must be `Header`, `Query`, or `Segment`. For `Header`/`Query`, also set `version_header_name` / `version_query_name`.
</details>

<details><summary><strong>11 · Release a revision</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"
  revision            = "2"

  releases = {
    ga = { name = "orders-v2-ga", notes = "Promote revision 2 to current." }
  }
}
```
</details>

<details><summary><strong>12 · OAuth2 authorization</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"

  oauth2_authorization = {
    authorization_server_name = "contoso-oauth"
    scope                     = "orders.read orders.write"
  }
}
```
</details>

<details><summary><strong>13 · Contact and license metadata</strong></summary>

```hcl
module "api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"

  contact = {
    name  = "API Platform Team"
    email = "api-platform@contoso.com"
    url   = "https://docs.contoso.com"
  }
  license = {
    name = "Proprietary"
    url  = "https://contoso.com/license"
  }
}
```
</details>

<details><summary><strong>14 · Multiple APIs at scale (for_each over the module)</strong></summary>

```hcl
locals {
  apis = {
    orders   = { display_name = "Orders API", path = "orders" }
    catalog  = { display_name = "Catalog API", path = "catalog" }
    payments = { display_name = "Payments API", path = "payments" }
  }
}

module "api" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  for_each = local.apis

  name                = each.key
  resource_group_name = "rg-apim-eastus"
  api_management_name = module.apim.name
  display_name        = each.value.display_name
  path                = each.value.path
}
```
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition</strong></summary>

Resource group → API Management service → API (imported, with a policy and diagnostics), wired by output references.

```hcl
provider "azurerm" {
  features {}
}

module "apim_rg" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"
  name     = "rg-apim-eastus"
  location = "eastus"
  tags     = { environment = "prod", owner = "api-platform" }
}

module "apim" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management.git?ref=v1.0.0"
  name                = "apim-contoso-eastus"
  resource_group_name = module.apim_rg.name
  location            = "eastus"
  publisher_name      = "Contoso"
  publisher_email     = "api-platform@contoso.com"
  sku_name            = "Developer_1"
}

module "orders_api" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-api-management-api.git?ref=v1.0.0"
  name                = "orders"
  resource_group_name = module.apim_rg.name
  api_management_name = module.apim.name
  display_name        = "Orders API"
  path                = "orders"

  import = {
    content_format = "openapi-link"
    content_value  = "https://raw.githubusercontent.com/OAI/OpenAPI-Specification/main/examples/v3.0/petstore.yaml"
  }

  policies = {
    main = {
      xml_content = "<policies><inbound><rate-limit calls=\"100\" renewal-period=\"60\" /><base /></inbound></policies>"
    }
  }

  api_tags = { public = { name = "public" } }
}

output "orders_api_id" {
  value = module.orders_api.id
}
```

> 💡 The resource group and APIM service resolve before the API; the API's children reference the keystone, so Terraform orders everything without `depends_on`.
</details>

## 📥 Inputs

**Required**

| Name | Type | Description |
|---|---|---|
| `name` | `string` | API identifier. Force-new. |
| `resource_group_name` | `string` | Resource group of the APIM service. Force-new. |
| `api_management_name` | `string` | Parent API Management service name. Force-new. |

**Optional (selected)**

| Name | Type | Default | Description |
|---|---|---|---|
| `revision` | `string` | `"1"` | API revision. Force-new. |
| `display_name` | `string` | `null` | Display name. **Required unless `source_api_id` is set** — the provider enforces this in a `CustomizeDiff`. Note the exemption is `source_api_id` (cloning an existing API), **not** `import`. |
| `path` | `string` | `null` | Relative gateway path. |
| `protocols` | `list(string)` | `["https"]` | Exposed protocols (`http`/`https`/`ws`/`wss`). |
| `api_type` | `string` | `null` | `graphql`/`http`/`soap`/`websocket`. |
| `subscription_required` | `bool` | `true` | Require a subscription key. |
| `api_version` | `string` | `null` | Version identifier (maps to `version`). |
| `contact` / `license` / `import` / `oauth2_authorization` / `openid_authentication` / `subscription_key_parameter_names` | `object` | `null` | Optional nested blocks. |
| `diagnostics` / `policies` / `releases` / `schemas` / `api_tags` / `tag_descriptions` / `version_sets` | `map(object)` | `{}` | Child collections. |
| `timeouts` | `object` | `null` | Create/read/update/delete timeouts. |

<details><summary><strong>Full input schemas</strong></summary>

```hcl
variable "protocols" {
  type    = list(string)
  default = ["https"] # subset of http/https/ws/wss
}

variable "import" {
  type = object({
    content_format = string # openapi | openapi+json | openapi+json-link | openapi-link
    #                        | swagger-json | swagger-link-json | wadl-link-json | wadl-xml | wsdl | wsdl-link
    content_value = string
    wsdl_selector = optional(object({ endpoint_name = string, service_name = string }))
  })
  default = null
}

variable "diagnostics" {
  type = map(object({
    identifier                = string
    api_management_logger_id  = string
    sampling_percentage       = optional(number)
    always_log_errors         = optional(bool)
    log_client_ip             = optional(bool)
    verbosity                 = optional(string) # verbose | information | error
    http_correlation_protocol = optional(string) # None | Legacy | W3C
    operation_name_format     = optional(string) # Name | Url
  }))
  default = {}
}

variable "version_sets" {
  type = map(object({
    name                = string
    display_name        = string
    versioning_scheme   = string # Header | Query | Segment
    version_header_name = optional(string)
    version_query_name  = optional(string)
    description         = optional(string)
  }))
  default = {}
}
# ... policies, releases, schemas, api_tags, tag_descriptions follow the same keyed-map pattern.
```
</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | API Resource ID. | Emitted first. |
| `name` | API identifier. | |
| `is_current` | Whether this revision is current. | Computed. |
| `is_online` | Whether the API is reachable. | Computed. |
| `api_management_api_diagnostic_ids` | Map of diagnostic key → ID. | |
| `api_management_api_policy_ids` | Map of policy key → ID. | |
| `api_management_api_release_ids` | Map of release key → ID. | |
| `api_management_api_schema_ids` | Map of schema key → ID. | |
| `api_management_api_tag_ids` | Map of tag key → ID. | |
| `api_management_api_tag_description_ids` | Map of tag-description key → ID. | |
| `api_management_api_version_set_ids` | Map of version-set key → ID. | |

## 🧠 Architecture Notes

- **Revisions are force-new.** `name`, `resource_group_name`, `api_management_name`, and `revision` force a new API revision. Managing multiple revisions means multiple module instances or `revision` changes that create new copies.
- **The `version` reserved-name workaround.** Terraform reserves `version` as a module input, so this module exposes it as `api_version` and maps it to the resource's `version` argument in `main.tf`.
- **Intra-module dependency.** `tag_descriptions` reference `api_tags` by `api_tag_key`, producing an implicit dependency so tags are created first. All other children reference the keystone `this` by `id` or `name`.
- **No Azure `tags`.** This resource has no `tags` argument; use `api_tags` (API Management tags) instead. The universal tail is `timeouts` only — a deliberate deviation dictated by the schema.
- **Diagnostic scope.** Diagnostics expose the common scalar controls; the advanced per-request/response data-masking sub-blocks are out of scope for this module version.
- **`features {}` dependence.** The provider will not initialize without a caller-side `provider "azurerm" { features {} }` block; this module declares none.

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| Transport | `protocols = ["https"]` (HTTPS only) | add `"http"` |
| Access | `subscription_required = true` | set to `false` |
| Input safety | `protocols`, `api_type`, `import.content_format`, `versioning_scheme`, diagnostic enums validated at plan | — |
| Secrets | none accepted or emitted | — |

> The empty call exposes the API on HTTPS with a required subscription key. Relaxing transport or access is an explicit, reviewable change.

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag (`?ref=v1.0.0`) — never a branch.
- Plan-only artifact. `terraform plan` / `apply` are a separate, human-reviewed step against a sub-production environment, never in this authoring flow and never in CI.

## 🧪 Testing

The offline proof gate this module ships against:

- `terraform init -backend=false` — resolves the `azurerm ~> 4.0` provider without a backend.
- `terraform validate` — confirms the configuration, the deeply-typed `object()` schemas, and every `validation {}` block type-check.
- `terraform fmt -check` — confirms canonical formatting.

What only `plan`/`apply` against a live subscription can exercise: whether the parent APIM service and logger exist, whether an imported definition is valid, and the actual revision/release behavior. Those are validated in the separate human-reviewed deployment step.

## 💬 Example Output

```console
$ terraform output
id         = "/subscriptions/0000.../providers/Microsoft.ApiManagement/service/apim-contoso-eastus/apis/orders;rev=1"
name       = "orders"
is_current = true
is_online  = false
api_management_api_policy_ids = { "main" = "/subscriptions/0000.../apis/orders/policies/policy" }
api_management_api_tag_ids    = { "public" = "/subscriptions/0000.../apis/orders/tags/public" }
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `protocols must be a non-empty subset of ...` at plan | An invalid protocol value. | Use a subset of `http`, `https`, `ws`, `wss`. |
| `import.content_format must be one of ...` | An unsupported import format. | Use a supported format (openapi, openapi-link, wsdl, wsdl-link, etc.). |
| `versioning_scheme must be one of: Header, Query, Segment` | An invalid version-set scheme. | Use `Header`, `Query`, or `Segment`. |
| `The variable name "version" is reserved` (in your own root module) | Trying to pass `version` directly. | This module accepts `api_version`; use that. |
| Terraform wants to **replace** the API on a small change | A force-new field (`name`, `revision`, `api_management_name`, `resource_group_name`) changed. | Revert, or treat it as a new revision/migration. |
| Diagnostics fail to create | `api_management_logger_id` missing or wrong. | Point it at an existing API Management logger's resource ID. |
| `provider not initialized` / `features` error | Caller root module missing `provider "azurerm" { features {} }`. | Add the `features {}` block to the caller. |

## 🔗 Related Docs

- [`azurerm_api_management_api` resource](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api)
- [`azurerm_api_management_api_diagnostic`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_diagnostic) · [`_policy`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_policy) · [`_version_set`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_version_set)
- [Azure API Management documentation](https://learn.microsoft.com/azure/api-management/)
- Sibling modules: `terraform-azurerm-api-management`, `terraform-azurerm-api-management-api-operation`, `terraform-azurerm-api-management-product`, `terraform-azurerm-resource-group`
- This module's [`SCOPE.md`](./SCOPE.md)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
