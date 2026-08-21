# SCOPE — terraform-azurerm-api-management-api

## Design intent
Manages one API inside an existing API Management instance, together with the artifacts that describe and govern
it. The keystone `azurerm_api_management_api` is named `this`.

Seven child record types share the keystone's lifecycle and are rendered with `for_each` over keyed maps, so
adding or removing one never re-indexes the rest: policies, schemas, releases, diagnostics, tags, tag
descriptions, and the version set. Each describes *this* API and nothing else — a policy is not reusable across
APIs, a release names a revision of this API — so they belong to it rather than to sibling modules.

The instance itself is out of scope: this module attaches to one by name, so many API modules can populate a
single API Management instance without contending over it.

## In scope
- `azurerm_api_management_api` — keystone `this` (single).
- `azurerm_api_management_api_diagnostic` — `for_each` over a keyed map.
- `azurerm_api_management_api_policy` — `for_each` over a keyed map.
- `azurerm_api_management_api_release` — `for_each` over a keyed map.
- `azurerm_api_management_api_schema` — `for_each` over a keyed map.
- `azurerm_api_management_api_tag` — `for_each` over a keyed map.
- `azurerm_api_management_api_tag_description` — `for_each` over a keyed map.
- `azurerm_api_management_api_version_set` — `for_each` over a keyed map.

## Out of scope / consumed by id
- The resource group (consumed via `resource_group_name`; this module does not create it).
- Diagnostic settings — compose `terraform-azurerm-monitor-diagnostic-setting` against this resource's `id` and a Log Analytics workspace `id`.
- Private connectivity — compose `terraform-azurerm-private-endpoint` / `terraform-azurerm-private-dns-zone` against this resource's `id` where the service supports it.
- RBAC role assignments — compose `terraform-azurerm-role-assignments` at this resource's scope.
- Service-wide schemas — owned by `terraform-azurerm-api-management-global-schema`. An operation's request or response representation references one by its bare `schema_id`, so no Terraform reference exists between the two. This module's own `schemas` input creates the different, API-scoped `azurerm_api_management_api_schema` record.

## Consumes
| Input | Type | From |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` output `name` |
| `api_management_name` | `string` | `terraform-azurerm-api-management` output `name` (the parent APIM service) |
| `diagnostics[*].api_management_logger_id` | `string` | `terraform-azurerm-api-management-logger` output `id` |

## 🔑 Required Azure RBAC Roles / Permissions

Least privilege, at the smallest scope that works — which is the API Management instance, not the subscription:

| Scope | Role / permission | Why |
|---|---|---|
| The API Management instance | **API Management Service Contributor**, or a custom role granting `Microsoft.ApiManagement/service/apis/*` | The API and all seven of its child artifacts are written beneath the instance. |
| The Application Insights component or Log Analytics workspace behind a diagnostic | read on that resource | Only when `diagnostics` is used — the API diagnostic points at a logger already registered on the instance. |

> ⚠️ Note what this permission set allows: whoever can apply this configuration can replace the **policy** on this API,
> and an API Management policy can rewrite requests, strip headers, or change the backend a call reaches. It is
> closer to application code than to configuration, and worth reviewing as such.

## Azure Prerequisites
- An existing resource group in a supported US Azure region.
- The **`Microsoft.ApiManagement`** resource provider registered on the target subscription.
- An existing API Management instance — this module attaches to one by name and does not create it.
- For `diagnostics`: a logger already registered on that instance (the `terraform-azurerm-api-management-logger`
  module), and the Application Insights component or Log
  Analytics workspace it points at.
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription; the module declares none of these.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `id` | The API's Resource ID (first). | imports, diagnostics and role assignments at this scope — note the API Management child modules key off `name`, not this ID |
| `name` | azurerm_api_management_api name | diagnostics / tagging |
| `api_management_api_diagnostic_ids` | map: key → `azurerm_api_management_api_diagnostic` ID | downstream |
| `api_management_api_policy_ids` | map: key → `azurerm_api_management_api_policy` ID | downstream |
| `api_management_api_release_ids` | map: key → `azurerm_api_management_api_release` ID | downstream |
| `api_management_api_schema_ids` | map: key → `azurerm_api_management_api_schema` ID | downstream |
| `api_management_api_tag_ids` | map: key → `azurerm_api_management_api_tag` ID | downstream |
| `api_management_api_tag_description_ids` | map: key → `azurerm_api_management_api_tag_description` ID | downstream |
| `api_management_api_version_set_ids` | map: key → `azurerm_api_management_api_version_set` ID | downstream |

> No plaintext secret is emitted; any unavoidable secret output is marked `sensitive = true`.

## Provider gotchas
- **Force-new fields (verified against the live provider schema):** `name`, `resource_group_name`, `api_management_name`, and `revision` all force a new API (revision) to be created. Each distinct revision is a separately managed copy.
- **`protocols` defaults to `["https"]`** in this module — plaintext HTTP is off unless the caller adds `"http"`. Legal values: `http`, `https`, `ws`, `wss`.
- **`subscription_required` defaults to `true`** (the locked-down choice).
- **No Azure resource `tags`** — `azurerm_api_management_api` has no `tags` argument; API Management tags are modeled via the `api_tags` child collection. The universal tail is `timeouts` only.
- **The `version` argument is exposed as the `api_version` input** because `version` is a reserved module input name in Terraform.
- **`tag_descriptions` depend on `api_tags`** — each description references a tag created in the same module (via `api_tag_key`), so tags are created before their descriptions.
- **`import.content_format` is a closed set** (openapi, openapi+json, openapi+json-link, openapi-link, swagger-json, swagger-link-json, wadl-link-json, wadl-xml, wsdl, wsdl-link), and `version_sets[*].versioning_scheme` is one of Header/Query/Segment.
- The provider will not initialize without a caller-side `features {}` block; that is expected and belongs to the root module, not here.

## Design decisions
- Per this module suite's composite-module convention, the keystone is named `this` and children use `for_each` over keyed maps so a key rename never re-creates an unrelated child.
- Per this suite's secure-by-default convention, the empty call exposes the API on HTTPS only (`protocols = ["https"]`) and requires a subscription key (`subscription_required = true`); each relaxation is an explicit caller opt-out.
- The advanced per-request/response data-masking sub-blocks of `azurerm_api_management_api_diagnostic` are out of scope for this module version; diagnostics expose the common scalar controls (verbosity, sampling, correlation, client-IP logging). Deep request/response tracing is composed separately where needed.
- Cross-cutting concerns (subscription-level diagnostics, private endpoints, RBAC) are deliberately left to sibling modules and consumed by `id`, keeping this module composable.
- These are this module suite's conventions; all argument and force-new facts are confirmed against the live provider schema.
