# What an inbound rule must not open. In an HCP Terraform or Terraform Enterprise policy set it checks every
# azurerm_network_security_rule in a plan, whichever module or resource block it comes from. Rules written
# inside an azurerm_network_security_group are not checked.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_network_security_rule" "ssh_and_rdp_closed_to_internet" {
  enforcement_level = "advisory"

  # Only rules that let traffic in.
  filter = attrs.direction == "Inbound" && attrs.access == "Allow"

  locals {
    # The provider gives null or an empty string for the form that is not used. core::compact drops both.
    sources = core::concat(
      core::compact([attrs.source_address_prefix]),
      attrs.source_address_prefixes != null ? core::tolist(attrs.source_address_prefixes) : [],
    )
    ports = core::concat(
      core::compact([attrs.destination_port_range]),
      attrs.destination_port_ranges != null ? core::tolist(attrs.destination_port_ranges) : [],
    )

    from_anywhere = core::anytrue([
      for source in local.sources : source == "*" || core::lower(source) == "internet" || core::endswith(source, "/0")
    ])

    # A single port is a range that starts and ends with itself.
    ranges = [for port in local.ports : core::split("-", port == "*" ? "0-65535" : port)]
    opens_ssh_or_rdp = core::anytrue([
      for range in local.ranges : core::anytrue([
        for port in [22, 3389] : core::parseint(range[0], 10) <= port && core::parseint(core::reverse(range)[0], 10) >= port
      ])
    ])

    # SSH and RDP both start over TCP.
    covers_tcp = attrs.protocol == "Tcp" || attrs.protocol == "*"
  }

  enforce {
    condition     = !core::alltrue([local.covers_tcp, local.opens_ssh_or_rdp, local.from_anywhere])
    error_message = "Set source_address_prefix or source_address_prefixes to networks you know, or leave ports 22 and 3389 out of the rule, so that nobody on the internet can try to sign in over SSH or RDP. Ignore this if the rule is for a firewall appliance that filters the traffic itself."
  }
}
