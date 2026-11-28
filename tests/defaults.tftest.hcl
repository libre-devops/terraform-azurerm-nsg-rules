# Plan-time tests for the module. The azurerm provider is mocked, so no credentials, no
# features block, and no cloud calls are needed:
#   terraform init -backend=false && terraform test

mock_provider "azurerm" {}

variables {
  network_security_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-001/providers/Microsoft.Network/networkSecurityGroups/nsg-ldo-uks-tst-001"

  security_rules = {
    "AllowHttpsInbound" = {
      priority                   = 200
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "443"
      source_address_prefix      = "VirtualNetwork"
      destination_address_prefix = "*"
    }
  }
}

run "adds_rules_to_existing_nsg" {
  command = plan

  assert {
    condition     = length(azurerm_network_security_rule.this) == 1
    error_message = "One rule should be created from security_rules."
  }

  assert {
    condition     = azurerm_network_security_rule.this["AllowHttpsInbound"].network_security_group_name == "nsg-ldo-uks-tst-001"
    error_message = "The rule should target the NSG name parsed from network_security_group_id."
  }

  assert {
    condition     = output.resource_group_name == "rg-ldo-uks-tst-001"
    error_message = "resource_group_name should be parsed from network_security_group_id."
  }
}

run "rejects_non_nsg_id" {
  command = plan

  variables {
    network_security_group_id = "/subscriptions/0000/resourceGroups/rg-ldo-uks-tst-001"
  }

  expect_failures = [var.network_security_group_id]
}

run "rejects_priority_out_of_range" {
  command = plan

  variables {
    security_rules = {
      "bad" = {
        priority                   = 99
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        destination_port_range     = "443"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    }
  }

  expect_failures = [var.security_rules]
}

run "rejects_invalid_access" {
  command = plan

  variables {
    security_rules = {
      "bad" = {
        priority                   = 300
        direction                  = "Inbound"
        access                     = "Permit"
        protocol                   = "Tcp"
        source_port_range          = "*"
        destination_port_range     = "443"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    }
  }

  expect_failures = [var.security_rules]
}

run "rejects_invalid_protocol" {
  command = plan

  variables {
    security_rules = {
      "bad" = {
        priority                   = 300
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "HTTP"
        source_port_range          = "*"
        destination_port_range     = "443"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    }
  }

  expect_failures = [var.security_rules]
}

run "rejects_invalid_direction" {
  command = plan

  variables {
    security_rules = {
      "bad" = {
        priority                   = 300
        direction                  = "Sideways"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        destination_port_range     = "443"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    }
  }

  expect_failures = [var.security_rules]
}

# azurerm 5 renamed or removed nothing on azurerm_network_security_rule, so a 4.x rule, using every
# argument the module passed before, still plans and reaches the resource unchanged.
run "full_rule_surface_reaches_resource" {
  command = plan

  variables {
    security_rules = {
      "AllowWebFromAsgInbound" = {
        priority                                   = 210
        direction                                  = "Inbound"
        access                                     = "Allow"
        protocol                                   = "Tcp"
        description                                = "Web ports between application security groups."
        source_port_ranges                         = ["1024-65535"]
        destination_port_ranges                    = ["80", "443"]
        source_application_security_group_ids      = ["/subscriptions/0000/resourceGroups/rg/providers/Microsoft.Network/applicationSecurityGroups/asg-web"]
        destination_application_security_group_ids = ["/subscriptions/0000/resourceGroups/rg/providers/Microsoft.Network/applicationSecurityGroups/asg-app"]
      }
      "AllowDnsOutbound" = {
        priority                     = 220
        direction                    = "Outbound"
        access                       = "Allow"
        protocol                     = "Udp"
        source_port_range            = "*"
        destination_port_range       = "53"
        source_address_prefixes      = ["10.0.0.0/24", "10.0.1.0/24"]
        destination_address_prefixes = ["10.0.2.4", "10.0.2.5"]
      }
    }
  }

  assert {
    condition     = azurerm_network_security_rule.this["AllowWebFromAsgInbound"].description == "Web ports between application security groups." && contains(azurerm_network_security_rule.this["AllowWebFromAsgInbound"].destination_port_ranges, "443") && contains(azurerm_network_security_rule.this["AllowWebFromAsgInbound"].source_port_ranges, "1024-65535")
    error_message = "description and the plural port ranges should reach the rule."
  }

  assert {
    condition     = length(azurerm_network_security_rule.this["AllowWebFromAsgInbound"].source_application_security_group_ids) == 1 && length(azurerm_network_security_rule.this["AllowWebFromAsgInbound"].destination_application_security_group_ids) == 1
    error_message = "The application security group ids should reach the rule."
  }

  assert {
    condition     = length(azurerm_network_security_rule.this["AllowDnsOutbound"].source_address_prefixes) == 2 && contains(azurerm_network_security_rule.this["AllowDnsOutbound"].destination_address_prefixes, "10.0.2.5") && azurerm_network_security_rule.this["AllowDnsOutbound"].destination_port_range == "53"
    error_message = "The plural address prefixes and the singular port range should reach the rule."
  }
}

run "timeouts_reach_rule" {
  command = plan

  variables {
    security_rules = {
      "AllowHttpsInbound" = {
        priority                   = 200
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        destination_port_range     = "443"
        source_address_prefix      = "VirtualNetwork"
        destination_address_prefix = "*"
        timeouts                   = { create = "45m", delete = "40m" }
      }
      "DenySshInbound" = {
        priority                   = 220
        direction                  = "Inbound"
        access                     = "Deny"
        protocol                   = "Tcp"
        source_port_range          = "*"
        destination_port_range     = "22"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
        timeouts                   = { read = "10m", update = "20m" }
      }
    }
  }

  assert {
    condition     = azurerm_network_security_rule.this["AllowHttpsInbound"].timeouts.create == "45m" && azurerm_network_security_rule.this["AllowHttpsInbound"].timeouts.delete == "40m"
    error_message = "A rule's timeouts should reach that rule."
  }

  assert {
    condition     = azurerm_network_security_rule.this["AllowHttpsInbound"].timeouts.read == null && azurerm_network_security_rule.this["AllowHttpsInbound"].timeouts.update == null
    error_message = "Timeouts the caller leaves out should stay unset, so the provider's defaults apply."
  }

  assert {
    condition     = azurerm_network_security_rule.this["DenySshInbound"].timeouts.read == "10m" && azurerm_network_security_rule.this["DenySshInbound"].timeouts.update == "20m" && azurerm_network_security_rule.this["DenySshInbound"].timeouts.create == null
    error_message = "Each rule should get its own timeouts, not another rule's."
  }
}

run "timeouts_unset_by_default" {
  command = plan

  assert {
    condition     = alltrue([for k in ["create", "read", "update", "delete"] : azurerm_network_security_rule.this["AllowHttpsInbound"].timeouts[k] == null])
    error_message = "No timeout should be set on a rule unless the caller sets one."
  }
}
