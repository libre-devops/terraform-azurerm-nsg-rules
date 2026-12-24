policytest {
  targets = ["nsg_rules.policy.hcl"]
}

# The rule in the module's minimal example. The module has no rules of its own.
resource "azurerm_network_security_rule" "minimal_example" {
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "VirtualNetwork"
    source_address_prefixes = null
    destination_port_range  = "443"
    destination_port_ranges = null
  }
}

# A public web server is fine.
resource "azurerm_network_security_rule" "https_from_internet" {
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "Internet"
    source_address_prefixes = null
    destination_port_range  = "443"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "ssh_from_known_network" {
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "203.0.113.0/24"
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

# The source is an application security group, so no address is given.
resource "azurerm_network_security_rule" "source_is_security_group" {
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = null
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

# Ping has no ports, so its rules name them all.
resource "azurerm_network_security_rule" "ping_from_internet" {
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Icmp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "*"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "ports_around_ssh_and_rdp" {
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = ""
    destination_port_ranges = ["0-21", "23-3388", "3390-65535"]
  }
}

resource "azurerm_network_security_rule" "ssh_from_anywhere" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "ssh_from_internet_tag" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "Internet"
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "rdp_from_every_ipv4_address" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "0.0.0.0/0"
    source_address_prefixes = null
    destination_port_range  = "3389"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "ssh_from_every_ipv6_address" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "::/0"
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

# The provider reads back an empty string for the form that is not used.
resource "azurerm_network_security_rule" "open_source_in_list" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = ""
    source_address_prefixes = ["203.0.113.0/24", "0.0.0.0/0"]
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "rdp_in_port_list" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = null
    destination_port_ranges = ["443", "3389"]
  }
}

resource "azurerm_network_security_rule" "ssh_at_end_of_range" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "20-22"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "rdp_at_start_of_range" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "3389-3400"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "every_port_open" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "*"
    destination_port_ranges = null
  }
}

resource "azurerm_network_security_rule" "every_protocol_open" {
  expect_failure = true
  attrs = {
    direction               = "Inbound"
    access                  = "Allow"
    protocol                = "*"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

# The deny rule in the module's complete example is left alone.
resource "azurerm_network_security_rule" "ssh_denied" {
  attrs = {
    direction               = "Inbound"
    access                  = "Deny"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}

# So is an outbound rule.
resource "azurerm_network_security_rule" "ssh_outbound" {
  attrs = {
    direction               = "Outbound"
    access                  = "Allow"
    protocol                = "Tcp"
    source_address_prefix   = "*"
    source_address_prefixes = null
    destination_port_range  = "22"
    destination_port_ranges = null
  }
}
