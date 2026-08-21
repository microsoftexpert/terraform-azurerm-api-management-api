resource "azurerm_api_management_api" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  api_management_name = var.api_management_name
  revision            = var.revision

  display_name          = var.display_name
  path                  = var.path
  protocols             = var.protocols
  api_type              = var.api_type
  subscription_required = var.subscription_required
  description           = var.description
  service_url           = var.service_url
  terms_of_service_url  = var.terms_of_service_url
  source_api_id         = var.source_api_id
  version               = var.api_version
  version_set_id        = var.version_set_id
  version_description   = var.version_description
  revision_description  = var.revision_description

  dynamic "contact" {
    for_each = var.contact != null ? [var.contact] : []
    content {
      email = try(contact.value.email, null)
      name  = try(contact.value.name, null)
      url   = try(contact.value.url, null)
    }
  }

  dynamic "import" {
    for_each = var.import != null ? [var.import] : []
    content {
      content_format = import.value.content_format
      content_value  = import.value.content_value

      dynamic "wsdl_selector" {
        for_each = try(import.value.wsdl_selector, null) != null ? [import.value.wsdl_selector] : []
        content {
          endpoint_name = wsdl_selector.value.endpoint_name
          service_name  = wsdl_selector.value.service_name
        }
      }
    }
  }

  dynamic "license" {
    for_each = var.license != null ? [var.license] : []
    content {
      name = try(license.value.name, null)
      url  = try(license.value.url, null)
    }
  }

  dynamic "oauth2_authorization" {
    for_each = var.oauth2_authorization != null ? [var.oauth2_authorization] : []
    content {
      authorization_server_name = oauth2_authorization.value.authorization_server_name
      scope                     = try(oauth2_authorization.value.scope, null)
    }
  }

  dynamic "openid_authentication" {
    for_each = var.openid_authentication != null ? [var.openid_authentication] : []
    content {
      openid_provider_name         = openid_authentication.value.openid_provider_name
      bearer_token_sending_methods = try(openid_authentication.value.bearer_token_sending_methods, null)
    }
  }

  dynamic "subscription_key_parameter_names" {
    for_each = var.subscription_key_parameter_names != null ? [var.subscription_key_parameter_names] : []
    content {
      header = subscription_key_parameter_names.value.header
      query  = subscription_key_parameter_names.value.query
    }
  }

  dynamic "timeouts" {
    for_each = var.timeouts != null ? [var.timeouts] : []
    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}

resource "azurerm_api_management_api_diagnostic" "diagnostic" {
  for_each = var.diagnostics

  identifier               = each.value.identifier
  resource_group_name      = var.resource_group_name
  api_management_name      = var.api_management_name
  api_name                 = azurerm_api_management_api.this.name
  api_management_logger_id = each.value.api_management_logger_id

  sampling_percentage       = try(each.value.sampling_percentage, null)
  always_log_errors         = try(each.value.always_log_errors, null)
  log_client_ip             = try(each.value.log_client_ip, null)
  verbosity                 = try(each.value.verbosity, null)
  http_correlation_protocol = try(each.value.http_correlation_protocol, null)
  operation_name_format     = try(each.value.operation_name_format, null)
}

resource "azurerm_api_management_api_policy" "policy" {
  for_each = var.policies

  resource_group_name = var.resource_group_name
  api_management_name = var.api_management_name
  api_name            = azurerm_api_management_api.this.name
  xml_content         = try(each.value.xml_content, null)
  xml_link            = try(each.value.xml_link, null)
}

resource "azurerm_api_management_api_release" "release" {
  for_each = var.releases

  api_id = azurerm_api_management_api.this.id
  name   = each.value.name
  notes  = try(each.value.notes, null)
}

resource "azurerm_api_management_api_schema" "schema" {
  for_each = var.schemas

  resource_group_name = var.resource_group_name
  api_management_name = var.api_management_name
  api_name            = azurerm_api_management_api.this.name
  schema_id           = each.value.schema_id
  content_type        = each.value.content_type
  value               = try(each.value.value, null)
  definitions         = try(each.value.definitions, null)
  components          = try(each.value.components, null)
}

resource "azurerm_api_management_api_tag" "tag" {
  for_each = var.api_tags

  api_id = azurerm_api_management_api.this.id
  name   = each.value.name
}

resource "azurerm_api_management_api_tag_description" "tag_description" {
  for_each = var.tag_descriptions

  api_tag_id                         = azurerm_api_management_api_tag.tag[each.value.api_tag_key].id
  description                        = try(each.value.description, null)
  external_documentation_url         = try(each.value.external_documentation_url, null)
  external_documentation_description = try(each.value.external_documentation_description, null)
}

resource "azurerm_api_management_api_version_set" "version_set" {
  for_each = var.version_sets

  name                = each.value.name
  resource_group_name = var.resource_group_name
  api_management_name = var.api_management_name
  display_name        = each.value.display_name
  versioning_scheme   = each.value.versioning_scheme
  version_header_name = try(each.value.version_header_name, null)
  version_query_name  = try(each.value.version_query_name, null)
  description         = try(each.value.description, null)
}
