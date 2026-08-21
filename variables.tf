###############################################################################
# Primary identity
###############################################################################

variable "name" {
  description = <<-EOT
    THIS IS THE API'S IDENTIFIER, NOT ITS DISPLAY NAME. It appears in the resource ID and in the
    management API; what a developer sees in the portal is `display_name`, which is a separate argument
    and is required (see below). Naming this after the product and versioning it - `orders-v2` rather
    than `api1` - is what makes a later revision comprehensible.

    THE PROVIDER'S RULE IS UNUSUALLY PERMISSIVE, WHICH IS ITS OWN HAZARD: `^[^*#&+]{1,256}$`. Up to 256
    characters, and the ONLY forbidden characters are `*`, `#`, `&` and `+`. **Spaces, slashes, colons
    and periods are all legal**, so a name pasted from a document is accepted and then has to be typed
    back exactly when anyone references the API. Keep to lowercase, digits and hyphens by convention
    rather than by constraint.

    Force-new. Changing it does not rename the API; it destroys one and creates another, taking every
    child record in this module with it.

    Name of the API within the API Management service (the API identifier).

    Immutable — changing it forces the API to be replaced.
  EOT
  type        = string

  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 256
    error_message = "name must be 1 to 256 characters - the provider's own bound."
  }

  validation {
    condition     = !can(regex("[*#&+]", var.name))
    error_message = "name may not contain any of * # & + - the provider's only character restriction. Note that spaces and slashes ARE accepted, which is why a name pasted from a document can apply cleanly and then be awkward to reference."
  }

  validation {
    condition     = var.name == trimspace(var.name)
    error_message = "name must not have leading or trailing whitespace. The provider permits spaces INSIDE the name, so a padded value is accepted and becomes part of the identifier every reference must match exactly."
  }
}

###############################################################################
# Required placement
###############################################################################

variable "resource_group_name" {
  description = <<-EOT
    The resource group holding the API MANAGEMENT SERVICE, not a group of your choosing - an API is a
    child of the service and cannot be placed anywhere else. Wire it from the api-management module rather
    than typing it twice.

    Force-new, via `commonschema.ResourceGroupName()`, so the flag lives in the helper rather than on the
    field and a `ForceNew: true` grep of the provider's resource file does not show it.

    Resource group that contains the API Management service. Immutable — changing it forces replacement.
  EOT
  type        = string

  validation {
    condition     = length(var.resource_group_name) <= 90 && !endswith(var.resource_group_name, ".")
    error_message = "resource_group_name must be at most 90 characters and may not end with a period - Azure's own rules for a resource group name."
  }

  validation {
    condition     = !startswith(var.resource_group_name, "/subscriptions/")
    error_message = "resource_group_name must be the group's NAME, not its Resource ID."
  }
}

variable "api_management_name" {
  description = <<-EOT
    The NAME of the parent API Management service, not its Resource ID - this resource takes a name where
    much of the provider takes an ID. Wire it from the api-management module's `name` output.

    Force-new. An API cannot be moved between services; doing so is a destroy and a create, and the
    gateway URL its consumers call belongs to the service rather than to the API.

    AN APIM SERVICE IS SLOW AND EXPENSIVE TO REPLACE, so in practice this argument is fixed for the life
    of the API. Treat a change here as a migration rather than an edit.

    Name of the parent API Management service (from the api-management module's
    `name` output).

    Immutable — changing it forces the API to be replaced.
  EOT
  type        = string
}

variable "revision" {
  description = <<-EOT
    EACH REVISION IS A SEPARATELY MANAGED COPY OF THE API, and this is the argument most likely to be
    misread as a version number. Revisions are for non-breaking changes you want to stage and test behind
    the same public identity; `api_version` (with a version set) is for breaking changes that consumers
    opt into. They are different mechanisms and they compose.

    REQUIRED IN THE PROVIDER, and force-new here. Changing it does not update the API - it creates
    another revision as a distinct Terraform resource, and the old one keeps existing. A configuration
    that bumps this in place is asking for two APIs where it wanted one.

    Whether a revision is the CURRENT one - the one the gateway actually serves - is not set here. It is
    governed by a release, which this module manages through the `releases` collection. See `is_current`,
    which reports the answer after apply.

    Revision of the API. Defaults to "1". Each distinct revision is a separately
    managed copy of the API.

    Immutable — changing it forces a new API revision to be created.
  EOT
  type        = string
  default     = "1"

  validation {
    condition     = length(trimspace(var.revision)) > 0
    error_message = "revision must not be empty - the provider requires it and checks StringIsNotEmpty. It defaults to \"1\" in this module."
  }
}

###############################################################################
# Optional API definition
###############################################################################

variable "display_name" {
  description = <<-EOT
    REQUIRED IN PRACTICE, AND AN EARLIER VERSION OF THIS MODULE'S README SAID IT WAS "required unless
    importing". THAT NAMES THE WRONG ESCAPE HATCH. The provider's rule, from a `CustomizeDiff` that
    appears nowhere in the published schema, is:

        `display_name`, `protocols` are required when `source_api_id` is not set

    The exemption is **`source_api_id`** - cloning from an API that already exists - and NOT `import`,
    which loads an OpenAPI or WSDL document into a new API. Those are different operations, and importing
    a specification does not excuse you from supplying a display name.

    SO THE EMPTY CALL OF THIS MODULE CANNOT PLAN. `display_name` and `source_api_id` both default to
    `null`, which trips the rule. (`protocols` defaults to `["https"]`, so the other half of the same rule
    is already satisfied.) The check below mirrors it so the failure names the variables you wrote,
    offline, rather than arriving from the provider mid-plan.

    Being `Computed` in the provider does not rescue it: the rule reads `d.GetRawConfig()`, so an
    unwritten value is null in the configuration and the rule fires regardless of what Azure would have
    filled in.

    THIS IS WHAT A DEVELOPER SEES IN THE PORTAL, unlike `name`, which is the identifier.

    Display name of the API. Required by the service unless the API is created purely via `import`; leave null only when importing.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.display_name != null || var.source_api_id != null
    error_message = "display_name is required unless source_api_id is set. The provider enforces this in a CustomizeDiff - \"`display_name`, `protocols` are required when `source_api_id` is not set\" - which appears nowhere in the published schema. NOTE THE EXEMPTION IS source_api_id (cloning an existing API), NOT import (loading an OpenAPI or WSDL document): importing a specification still requires a display name."
  }

  validation {
    condition     = var.display_name == null ? true : length(trimspace(var.display_name)) > 0
    error_message = "display_name must be non-empty when supplied - the provider checks StringIsNotEmpty. Omit the argument entirely if you are cloning with source_api_id."
  }
}

variable "path" {
  description = <<-EOT
    THE PATH SEGMENT APPENDED TO THE GATEWAY URL, and it is what consumers actually call - the full
    address is the service's `gateway_url` plus this value plus the operation's own URL template.

    MAY BE EMPTY, WHICH IS A REAL CHOICE RATHER THAN AN OVERSIGHT: an API with an empty path sits at the
    gateway root, which is fine for exactly one API per service and a collision for the second. The
    provider's rule is `^(?:|[\w]|[\w.][\w-/.:]{0,398}[\w-])$` - up to 400 characters, and it must NOT
    start or end with `/`.

    IT MUST BE UNIQUE WITHIN THE SERVICE, and nothing here can check that. Two APIs sharing a path is an
    apply-time failure from the service, not a plan-time one, and it is the usual collision when several
    teams publish into one API Management instance.

    Relative path (URL suffix) that uniquely identifies this API within the gateway. Leave null only for revision/version scenarios that inherit it.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.path == null ? true : length(var.path) <= 400
    error_message = "path must be at most 400 characters - the provider's own bound."
  }

  validation {
    condition     = var.path == null ? true : (!startswith(var.path, "/") && !endswith(var.path, "/"))
    error_message = "path must not start or end with \"/\" - the provider refuses both. An empty string IS legal and puts the API at the gateway root, which only one API per service can do."
  }
}

variable "protocols" {
  description = <<-EOT
    DEFAULTS TO `["https"]` IN THIS MODULE, WHICH IS THE LOCKED-DOWN CHOICE AND NOT THE PROVIDER'S. The
    provider leaves the field Optional and Computed with no default at all; adding `"http"` here exposes
    the API over cleartext, and nothing in Azure will object.

    THE VALUES ARE CASE-SENSITIVE AND LOWERCASE: `http`, `https`, `ws`, `wss`. `HTTPS` is refused. The
    websocket protocols pair with `api_type = "websocket"`, which carries its own requirement - see
    `api_type`.

    THE PROVIDER STORES THIS AS A SET while this module types it as a list, so duplicates you write here
    are silently collapsed rather than refused. Order is not significant either.

    REQUIRED IN PRACTICE, together with `display_name`, unless `source_api_id` is set - the module's
    default satisfies this half of that rule automatically.

    Protocols the API is exposed on. Defaults to ["https"] — plaintext HTTP is
    disabled unless the caller explicitly adds "http".

    Legal values: "http", "https", "ws", "wss".
  EOT
  type        = list(string)
  default     = ["https"]

  validation {
    condition     = length(var.protocols) > 0 && alltrue([for p in var.protocols : contains(["http", "https", "ws", "wss"], p)])
    error_message = "protocols must be a non-empty subset of: \"http\", \"https\", \"ws\", \"wss\"."
  }

  validation {
    condition     = alltrue([for p in var.protocols : p == lower(p)])
    error_message = "protocols values are LOWERCASE and matched case-sensitively: http, https, ws, wss. \"HTTPS\" is refused by the provider, and it is the spelling people reach for."
  }

  validation {
    condition     = length(var.protocols) == length(distinct(var.protocols))
    error_message = "protocols contains a duplicate. The provider stores this as a SET, so a duplicate would be collapsed silently rather than refused - it is listed here because a duplicate usually means one entry was meant to be a different protocol."
  }
}

variable "api_type" {
  description = <<-EOT
    `websocket` CARRIES A REQUIREMENT THE OTHER TYPES DO NOT: the provider refuses it unless `service_url`
    is set, at plan, from a `CustomizeDiff` that appears nowhere in the published schema - "`service_url`
    is required when `api_type` is `websocket`". Mirrored below so the error names both variables.

    The four values are lowercase and case-sensitive: `graphql`, `http`, `soap`, `websocket`. Omitting the
    argument lets Azure decide, which in practice means `http`.

    A websocket API also wants `ws` or `wss` in `protocols`; that pairing is not enforced by the provider,
    so an API declared `websocket` while exposing only `https` is accepted and will not do what you
    intended.

    Type of the API. Leave null for the provider default (http/REST).

    Legal values: null, "graphql", "http", "soap", "websocket".
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.api_type == null || contains(["graphql", "http", "soap", "websocket"], var.api_type)
    error_message = "api_type must be null, \"graphql\", \"http\", \"soap\", or \"websocket\"."
  }

  validation {
    condition     = var.api_type == null ? true : (var.api_type != "websocket" || (var.service_url != null && length(trimspace(coalesce(var.service_url, "x"))) > 0))
    error_message = "api_type = \"websocket\" requires service_url. The provider refuses this at plan - \"`service_url` is required when `api_type` is `websocket`\" - from a CustomizeDiff that is absent from the published schema. A websocket API has to know where to proxy to."
  }

  validation {
    condition     = var.api_type == null ? true : var.api_type == lower(var.api_type)
    error_message = "api_type is LOWERCASE and matched case-sensitively: graphql, http, soap, websocket. \"HTTP\" and \"GraphQL\" are both refused."
  }
}

variable "subscription_required" {
  description = <<-EOT
    DEFAULTS TO `true` IN THIS MODULE, WHICH IS THE LOCKED-DOWN CHOICE. Setting it to `false` makes the
    API callable by anyone who can reach the gateway, with no subscription key - and that is a decision
    about exposure, not about convenience.

    IT IS NOT AUTHENTICATION. A subscription key identifies a consumer and lets API Management apply
    quotas and rate limits to them; it is not proof of identity and it is routinely embedded in client
    applications where anyone can read it. An API that needs to know WHO is calling needs a `validate-jwt`
    policy as well.

    WHERE THE KEY IS EXPECTED is governed by `subscription_key_parameter_names`; if you leave that unset,
    the defaults are the `Ocp-Apim-Subscription-Key` header and the `subscription-key` query parameter.

    Whether a subscription key is required to call the API. Defaults to true (the locked-down choice); set false only for deliberately open APIs.
  EOT
  type        = bool
  default     = true
}

variable "description" {
  description = <<-EOT
    SHOWN TO DEVELOPERS IN THE PORTAL, so it is published text rather than an internal note. It supports
    Markdown, and it is the field most likely to be the only explanation of what the API is for that a
    consumer ever reads.

    Do not put internal hostnames, ticket references or team contact details here. A developer portal can
    be opened to partners or to the public, and this travels with it.

    It updates in place, so it is one of the few things about this resource that can be corrected without
    touching the API's identity.

    Optional description of the API.
  EOT
  type        = string
  default     = null
}

variable "service_url" {
  description = <<-EOT
    WHERE API MANAGEMENT FORWARDS REQUESTS - the backend behind the gateway. Leaving it null is legitimate
    for an API whose operations each carry their own backend, or one served entirely by policy.

    REQUIRED WHEN `api_type` IS `websocket`, enforced by the provider at plan and mirrored on `api_type`
    in this module.

    IT IS NOT A SECURITY BOUNDARY. The URL is stored in plain text, is visible to anyone who can read the
    API definition, and points at whatever it says - including an internal host that only the gateway can
    reach. Restricting who may reach the backend is the backend's job and the network's, not this
    argument's.

    Optional absolute URL of the backend service implementing the API.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.service_url == null ? true : can(regex("^(https?|wss?)://", var.service_url))
    error_message = "service_url must be an http://, https://, ws:// or wss:// URL when supplied. THE WEBSOCKET SCHEMES ARE DELIBERATELY ACCEPTED: api_type = \"websocket\" requires a service_url, and such a backend is addressed as ws:// or wss://, so refusing them would contradict that requirement. The provider applies no validator here at all, so this check exists only to catch a value that is not a URL - prefer the encrypted scheme in each pair, because the hop from the gateway to your backend is a real network hop and is not covered by `protocols`, which governs only the hop from the caller to the gateway."
  }
}

variable "terms_of_service_url" {
  description = <<-EOT
    PUBLISHED IN THE PORTAL ALONGSIDE THE API, and it is a link rather than an agreement - nothing in
    API Management requires a consumer to have read or accepted it, and no gate is applied on their
    behalf.

    Point it at a stable URL you control rather than at a document location that moves. It updates in
    place, but a link that has already been published and then broken is worse than one that was never
    there.

    Part of the same publishing metadata as `description`, `license` and `contact`.

    Optional URL to the API's terms of service.
  EOT
  type        = string
  default     = null
}

variable "source_api_id" {
  description = <<-EOT
    THE ONE ARGUMENT THAT EXEMPTS YOU FROM `display_name` AND `protocols`. Setting it clones an API that
    already exists in the service; leaving it null means you are describing a new API and the provider
    requires both of those to be supplied - see the check on `display_name`.

    IT IS NOT THE SAME AS `import`, AND THE TWO ARE EASY TO CONFUSE. `source_api_id` copies another API
    resource inside API Management. `import` loads an OpenAPI, WSDL or WADL DOCUMENT into this API. Only
    the first exempts you from `display_name`.

    Optional resource ID of a source API to copy into this API (used for revisions/versions).
  EOT
  type        = string
  default     = null
}

# Named api_version because "version" is a reserved module input name in Terraform;
# it maps to the resource's `version` argument in main.tf.
variable "api_version" {
  description = <<-EOT
    EXPOSED AS `api_version` BECAUSE `version` IS A RESERVED TERRAFORM VARIABLE NAME - it is a
    `module`-block meta-argument, so `variable "version"` is a hard parse error. The provider's argument
    really is called `version`, which matters when you read its errors: a failure about `version` is about
    this input.

    IT REQUIRES `version_set_id`, AND THE PROVIDER REFUSES THE PAIRING AT PLAN: "setting `version` without
    the required `version_set_id`". That rule lives in a `CustomizeDiff` and appears nowhere in the
    published schema. The check below mirrors it so the error names `api_version` - the argument you
    actually typed - rather than `version`.

    VERSIONS AND REVISIONS ARE DIFFERENT MECHANISMS. A version is a breaking change that consumers opt
    into by calling a different URL, header or query parameter (see `version_sets.versioning_scheme`); a
    revision is a staged, non-breaking change behind the same public identity. Reaching for the wrong one
    is the usual API Management modelling mistake.

    Optional version identifier for this API (requires version_set_id). Maps to the API's `version` argument.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.api_version == null ? true : var.version_set_id != null
    error_message = "api_version requires version_set_id. The provider refuses the pairing at plan with \"setting `version` without the required `version_set_id`\" - note it says `version`, because this module renames that argument to api_version (`version` is a reserved Terraform variable name). A version without a version set has nothing to describe how consumers select it."
  }
}

variable "version_set_id" {
  description = <<-EOT
    THE VERSION SET DECIDES HOW CONSUMERS SELECT A VERSION - by URL segment, by header or by query
    parameter (`versioning_scheme`). Without one, a version identifier has nothing to attach to, which is
    why the provider refuses `api_version` unless this is set.

    Create the set through this module's `version_sets` collection, or pass an existing set's ID. The two
    routes are equivalent to the API; the collection exists so a single module call can own both.

    Leaving this null is correct for an API that is not versioned at all - which is most APIs until the
    first breaking change.

    Optional resource ID of the API version set this API belongs to.
  EOT
  type        = string
  default     = null
}

variable "version_description" {
  description = <<-EOT
    Free text describing what this VERSION is, shown alongside the API in the portal. It has no effect on
    routing or on how consumers select the version - that is `version_sets.versioning_scheme`.

    Worth writing precisely, because a version is a breaking change that consumers must migrate to
    deliberately, and this is where you say what broke.

    Optional description of the API version.
  EOT
  type        = string
  default     = null
}

variable "revision_description" {
  description = <<-EOT
    Free text describing what this REVISION changed, shown in the portal and in the revision list. The
    provider checks only that it is non-empty when supplied.

    Revisions are the mechanism for staged, non-breaking changes, and they accumulate - so this field is
    what distinguishes revision 7 from revision 6 a year later. It is the cheapest documentation in this
    module and the most often left blank.

    Optional description of the API revision.
  EOT
  type        = string
  default     = null
}

###############################################################################
# Optional nested blocks (max one each)
###############################################################################

variable "contact" {
  description = <<-EOT
    PUBLISHING METADATA: who a developer should contact about this API, shown in the portal.

    THIS IS PUBLISHED TEXT AND OFTEN A REAL PERSON'S DETAILS. A developer portal can be opened to partners
    or to the public, so prefer a team alias and a team URL over an individual's name and address -
    and treat it as personal data if you do put a person there.

    The provider declares this block with `MinItems: 1` and `MaxItems: 1`, so it is a single optional
    block rather than a list: supply it or omit it. Populated automatically from an imported OpenAPI
    document's contact object, like `license`.

    Optional API contact information.
      contact = { email = optional, name = optional, url = optional }
  EOT
  type = object({
    email = optional(string)
    name  = optional(string)
    url   = optional(string)
  })
  default = null
}

variable "import" {
  description = <<-EOT
    Optional import of an API definition (OpenAPI, WSDL, WADL, etc.).
      import = {
        content_format = "openapi" | "openapi+json" | "openapi+json-link" | "openapi-link"
                       | "swagger-json" | "swagger-link-json" | "wadl-link-json" | "wadl-xml"
                       | "wsdl" | "wsdl-link"
        content_value  = "<definition content or URL>"
        wsdl_selector  = optional { endpoint_name, service_name }   # for SOAP/WSDL imports
      }
  EOT
  type = object({
    content_format = string
    content_value  = string
    wsdl_selector = optional(object({
      endpoint_name = string
      service_name  = string
    }))
  })
  default = null

  validation {
    condition = var.import == null || contains([
      "openapi", "openapi+json", "openapi+json-link", "openapi-link",
      "swagger-json", "swagger-link-json", "wadl-link-json", "wadl-xml",
      "wsdl", "wsdl-link"
    ], try(var.import.content_format, ""))
    error_message = "import.content_format must be one of the supported formats (openapi, openapi+json, openapi+json-link, openapi-link, swagger-json, swagger-link-json, wadl-link-json, wadl-xml, wsdl, wsdl-link)."
  }
}

variable "license" {
  description = <<-EOT
    PUBLISHING METADATA, SHOWN IN THE DEVELOPER PORTAL. It names the licence under which the API is
    offered and links to its text; it enforces nothing and gates nothing.

    Populated automatically when you `import` an OpenAPI document that carries a licence object, which is
    the usual way it gets set - so a value appearing here without anyone typing it is expected rather than
    suspicious.

    Updates in place.

    Optional API license information.
      license = { name = optional, url = optional }
  EOT
  type = object({
    name = optional(string)
    url  = optional(string)
  })
  default = null
}

variable "oauth2_authorization" {
  description = <<-EOT
    MUTUALLY EXCLUSIVE WITH `openid_authentication` - the provider declares `ConflictsWith` between the
    two, which never appears in the binary schema. An API carries at most one authorization-server
    association, and the check below mirrors that so the failure names both variables offline.

    THIS DOES NOT ENFORCE AUTHENTICATION. It associates the API with an authorization server so the
    developer portal can obtain tokens and document the flow. **Requests are not rejected because of this
    setting** - enforcement is a policy (`validate-jwt`) applied through the `policies` collection. An API
    with an OAuth2 association and no policy is documented as protected and is not protected.

    Optional OAuth2 authorization settings referencing an existing authorization server.
      oauth2_authorization = { authorization_server_name = "<name>", scope = optional }
  EOT
  type = object({
    authorization_server_name = string
    scope                     = optional(string)
  })
  default = null

  validation {
    condition     = var.oauth2_authorization == null || var.openid_authentication == null
    error_message = "oauth2_authorization and openid_authentication are mutually exclusive - the provider declares ConflictsWith between them, which is invisible in the binary schema. Choose one authorization-server association. (The check is carried here rather than on both, because two variables validating each other is rejected as a cycle.)"
  }
}

variable "openid_authentication" {
  description = <<-EOT
    MUTUALLY EXCLUSIVE WITH `oauth2_authorization` - see that variable, which carries the check for both
    (a validation condition must reference its own variable, and two variables validating each other is
    rejected as a cycle).

    AS WITH OAUTH2, THIS IS DOCUMENTATION AND PORTAL WIRING RATHER THAN ENFORCEMENT. Tokens are validated
    by a `validate-jwt` policy, not by this association. An API that names an OpenID provider here and
    applies no policy accepts unauthenticated requests.

    Optional OpenID Connect authentication settings referencing an existing OpenID provider.
      openid_authentication = {
        openid_provider_name         = "<name>"
        bearer_token_sending_methods = optional(list(string))  # e.g. ["authorizationHeader"]
      }
  EOT
  type = object({
    openid_provider_name         = string
    bearer_token_sending_methods = optional(list(string))
  })
  default = null
}

variable "subscription_key_parameter_names" {
  description = <<-EOT
    WHERE API MANAGEMENT LOOKS FOR THE SUBSCRIPTION KEY. Leaving it unset takes Azure's defaults: the
    `Ocp-Apim-Subscription-Key` HEADER and the `subscription-key` QUERY parameter, both accepted.

    THE QUERY-PARAMETER PATH IS THE ONE TO THINK ABOUT. A key in a query string is written to gateway
    logs, to any proxy in front of it, and to browser history - which is why a deployment that cares about
    key hygiene names a header here and gives the query parameter a value nobody publishes, rather than
    relying on clients to choose the safer of the two.

    Renaming these does not add security by itself; it changes where the key is expected. Only
    `subscription_required` decides whether a key is needed at all.

    Optional override of the header/query parameter names used to pass the
    subscription key.
      subscription_key_parameter_names = { header = "<header>", query = "<query param>" }
  EOT
  type = object({
    header = string
    query  = string
  })
  default = null
}

###############################################################################
# Child collections (for_each over keyed maps)
###############################################################################

variable "diagnostics" {
  description = <<-EOT
    API-level diagnostics, keyed by a stable name. `identifier` selects the
    logging target (typically "applicationinsights" or "azuremonitor") and
    `api_management_logger_id` references the logger to write to.
      diagnostics = {
        appinsights = {
          identifier               = "applicationinsights"
          api_management_logger_id = "<logger resource ID>"
          sampling_percentage      = optional number   # 0.0 - 100.0
          always_log_errors        = optional bool
          log_client_ip            = optional bool
          verbosity                = optional "verbose" | "information" | "error"
          http_correlation_protocol = optional "None" | "Legacy" | "W3C"
          operation_name_format    = optional "Name" | "Url"
        }
      }
  EOT
  type = map(object({
    identifier                = string
    api_management_logger_id  = string
    sampling_percentage       = optional(number)
    always_log_errors         = optional(bool)
    log_client_ip             = optional(bool)
    verbosity                 = optional(string)
    http_correlation_protocol = optional(string)
    operation_name_format     = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for d in values(var.diagnostics) :
      contains(["applicationinsights", "azuremonitor"], d.identifier) &&
      (d.verbosity == null || contains(["verbose", "information", "error"], d.verbosity)) &&
      (d.http_correlation_protocol == null || contains(["None", "Legacy", "W3C"], d.http_correlation_protocol)) &&
      (d.operation_name_format == null || contains(["Name", "Url"], d.operation_name_format))
    ])
    error_message = "In diagnostics: identifier must be applicationinsights/azuremonitor; verbosity must be verbose/information/error; http_correlation_protocol must be None/Legacy/W3C; operation_name_format must be Name/Url."
  }
}

variable "policies" {
  description = <<-EOT
    API-level policies, keyed by a stable name. Provide exactly one of
    `xml_content` (inline policy XML) or `xml_link` (URL to policy XML) per entry.
      policies = { main = { xml_content = "<policies>...</policies>" } }
  EOT
  type = map(object({
    xml_content = optional(string)
    xml_link    = optional(string)
  }))
  default = {}
}

variable "releases" {
  description = <<-EOT
    API releases (which promote a revision to be current), keyed by a stable name.
      releases = { v1 = { name = "release-v1", notes = optional } }
  EOT
  type = map(object({
    name  = string
    notes = optional(string)
  }))
  default = {}
}

variable "schemas" {
  description = <<-EOT
    API schemas, keyed by a stable name.
      schemas = {
        orders = {
          schema_id    = "orders"
          content_type = "application/vnd.oai.openapi.components+json"
          value        = optional(string)  # inline schema document
          definitions  = optional(string)  # Swagger/JSON definitions
          components   = optional(string)  # OpenAPI components
        }
      }
  EOT
  type = map(object({
    schema_id    = string
    content_type = string
    value        = optional(string)
    definitions  = optional(string)
    components   = optional(string)
  }))
  default = {}
}

variable "api_tags" {
  description = <<-EOT
    Tags associated with the API (API Management tags, not Azure resource tags),
    keyed by a stable name. Each entry's `name` is the tag name.
      api_tags = { public = { name = "public" } }
  EOT
  type = map(object({
    name = string
  }))
  default = {}
}

variable "tag_descriptions" {
  description = <<-EOT
    Descriptions attached to an API tag, keyed by a stable name. `api_tag_key`
    references a key in `api_tags` (the tag this description belongs to).
      tag_descriptions = {
        public = {
          api_tag_key                        = "public"
          description                        = optional(string)
          external_documentation_url         = optional(string)
          external_documentation_description = optional(string)
        }
      }
  EOT
  type = map(object({
    api_tag_key                        = string
    description                        = optional(string)
    external_documentation_url         = optional(string)
    external_documentation_description = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for td in values(var.tag_descriptions) : td.api_tag_key != null && td.api_tag_key != ""])
    error_message = "Each tag_descriptions entry must set api_tag_key to the key of an api_tags entry."
  }
}

variable "version_sets" {
  description = <<-EOT
    API version sets co-managed with this API, keyed by a stable name.
      version_sets = {
        orders = {
          name              = "orders-versions"
          display_name      = "Orders API versions"
          versioning_scheme = "Segment"   # "Header" | "Query" | "Segment"
          version_header_name = optional(string)  # required when scheme = "Header"
          version_query_name  = optional(string)  # required when scheme = "Query"
          description         = optional(string)
        }
      }
  EOT
  type = map(object({
    name                = string
    display_name        = string
    versioning_scheme   = string
    version_header_name = optional(string)
    version_query_name  = optional(string)
    description         = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for vs in values(var.version_sets) : contains(["Header", "Query", "Segment"], vs.versioning_scheme)])
    error_message = "Each version_sets entry's versioning_scheme must be one of: Header, Query, Segment."
  }
}

###############################################################################
# Universal tail
###############################################################################
# Note: azurerm_api_management_api does not support Azure resource `tags`
# (API Management tags are modeled via the api_tags child collection above), so
# the tags portion of the universal tail is intentionally omitted for this module.

variable "timeouts" {
  description = <<-EOT
    Optional operation timeouts as Go duration strings, for example "45m". Omit for the provider's
    defaults, which are create 30m, read 5m, update 30m and delete 30m.

    RAISE `create` WHEN YOU ARE IMPORTING A LARGE SPECIFICATION. An `import` block makes API Management
    parse an OpenAPI or WSDL document and generate every operation from it, which is far slower than
    creating an empty API - and a specification with hundreds of operations is where the default gets
    tight.

    THE DELETE TAKES THE CHILDREN WITH IT. Destroying the API removes its operations, policies, schemas,
    releases and diagnostics; the timeout governs how long Terraform waits, not what is removed.

    OBJECT-TYPE CONVERSION SILENTLY DISCARDS UNKNOWN KEYS, so a misspelled key produces no error at
    `validate`, none at `plan`, and no trace in the value the provider receives.
  EOT
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null

  validation {
    condition = var.timeouts == null ? true : length([
      for v in [var.timeouts.create, var.timeouts.read, var.timeouts.update, var.timeouts.delete] :
      v if v != null && !can(regex("^[0-9]+(ns|us|ms|s|m|h)([0-9]+(ns|us|ms|s|m|h))*$", trimspace(v)))
    ]) == 0
    error_message = "each timeout must be a Go duration such as \"30s\", \"45m\" or \"1h30m\". Anchored at both ends: a pattern testing only the final character accepts values like \"abcm\"."
  }

  validation {
    condition = var.timeouts == null ? true : length([
      for v in [var.timeouts.create, var.timeouts.read, var.timeouts.update, var.timeouts.delete] :
      v if v != null && can(regex("^0+(ns|us|ms|s|m|h)?$", trimspace(v)))
    ]) == 0
    error_message = "a timeout of zero aborts the operation immediately - it does not disable the limit and does not fall back to the provider default. Omit the key instead."
  }
}
