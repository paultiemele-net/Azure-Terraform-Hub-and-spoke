locals {
  subnet_ids = [
    azurerm_subnet.subnet_frontend_cus.id,
    azurerm_subnet.subnet_frontend_cus.id,

    azurerm_subnet.subnet_backend1_cus.id,
    azurerm_subnet.subnet_backend1_cus.id,

    azurerm_subnet.subnet_backend2_cus.id,
    azurerm_subnet.subnet_backend2_cus.id
  ]
}
# Bastion public ip that I'll attach to a particular subnet of the vnet 
resource "azurerm_public_ip" "bastion_pip_cus" {
  name                = "pip-bastion-cus"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Creation of the Bastion to allow private rdp connection
resource "azurerm_bastion_host" "bastion_cus" {
  name                = "bastion-cus"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  sku = "Standard"

  ip_configuration {
    name                 = "bastion-ipconfig"
    subnet_id            = azurerm_subnet.bastion_subnet_cus.id
    public_ip_address_id = azurerm_public_ip.bastion_pip_cus.id
  }
}

#Creation of the Network Security group
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-Test-VM"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

#Rule to allow rdp connection from the Bastion subnet
  security_rule {
    name                       = "Allow-RDP-from-Bastion"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "10.0.200.0/26"
    destination_address_prefix = "*"
  }
 
}

#Creation od the NIC
resource "azurerm_network_interface" "nic" {
  count = length(local.subnet_ids)

  name                = "nic-Test-VM-${count.index + 1}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = local.subnet_ids[count.index]
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "nic_nsg" {
  count = length(local.subnet_ids)

  network_interface_id      = azurerm_network_interface.nic[count.index].id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

#Creation of the Windows VMs
resource "azurerm_windows_virtual_machine" "winvm" {
  count = length(local.subnet_ids)
  name                = lower(replace(var.vm_names[count.index], "-", ""))
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = "Standard_B1s"

  admin_username = var.admin_username
  admin_password = var.admin_password

  network_interface_ids = [
    azurerm_network_interface.nic[count.index].id
  ]

  os_disk {
    name                 = "osdisk-cus-${count.index + 1}"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }
}



#2 Creation of VMs for RG-NCUS

locals {
  subnet_ids_ncus = [
    azurerm_subnet.subnet_frontend_ncus.id,
    azurerm_subnet.subnet_frontend_ncus.id,

    azurerm_subnet.subnet_backend1_ncus.id,
    azurerm_subnet.subnet_backend1_ncus.id,

    azurerm_subnet.subnet_backend2_ncus.id,
    azurerm_subnet.subnet_backend2_ncus.id
  ]
}

resource "azurerm_public_ip" "public_ip_ncus" {
  count = length(local.subnet_ids_ncus)

  name                = "pip-NCUS-VM-${count.index + 1}"
  location            = azurerm_resource_group.rg2.location
  resource_group_name = azurerm_resource_group.rg2.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_security_group" "nsg_ncus" {
  name                = "nsg-NCUS-VM"
  location            = azurerm_resource_group.rg2.location
  resource_group_name = azurerm_resource_group.rg2.name

  security_rule {
    name                       = "Allow-RDP"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "73.132.226.28"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface" "nic_ncus" {
  count = length(local.subnet_ids_ncus)

  name                = "nic-NCUS-VM-${count.index + 1}"
  location            = azurerm_resource_group.rg2.location
  resource_group_name = azurerm_resource_group.rg2.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = local.subnet_ids_ncus[count.index]
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.public_ip_ncus[count.index].id
  }
}

resource "azurerm_network_interface_security_group_association" "nic_nsg_ncus" {
  count = length(local.subnet_ids_ncus)

  network_interface_id      = azurerm_network_interface.nic_ncus[count.index].id
  network_security_group_id = azurerm_network_security_group.nsg_ncus.id
}

resource "azurerm_windows_virtual_machine" "winvm_ncus" {
  count = length(local.subnet_ids_ncus)

  name                = lower(replace(var.vm_names_ncus[count.index], "-", ""))
  resource_group_name = azurerm_resource_group.rg2.name
  location            = azurerm_resource_group.rg2.location
  size                = "Standard_B1s"

  admin_username = var.admin_username
  admin_password = var.admin_password

  network_interface_ids = [
    azurerm_network_interface.nic_ncus[count.index].id
  ]

  os_disk {
    name                 = "osdisk-ncus-${count.index + 1}"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }
}



#3 Creation of VMs for RG-MEX

locals {
  subnet_ids_mex = [
    azurerm_subnet.subnet_frontend_mex.id,
    azurerm_subnet.subnet_frontend_mex.id,

    azurerm_subnet.subnet_backend1_mex.id,
    azurerm_subnet.subnet_backend1_mex.id,

    azurerm_subnet.subnet_backend2_mex.id,
    azurerm_subnet.subnet_backend2_mex.id
  ]
}

resource "azurerm_public_ip" "public_ip_mex" {
  count = length(local.subnet_ids_mex)

  name                = "pip-MEX-VM-${count.index + 1}"
  location            = azurerm_resource_group.rg3.location
  resource_group_name = azurerm_resource_group.rg3.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_security_group" "nsg_mex" {
  name                = "nsg-MEX-VM"
  location            = azurerm_resource_group.rg3.location
  resource_group_name = azurerm_resource_group.rg3.name

  security_rule {
    name                       = "Allow-RDP"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "73.132.226.28"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface" "nic_mex" {
  count = length(local.subnet_ids_mex)

  name                = "nic-MEX-VM-${count.index + 1}"
  location            = azurerm_resource_group.rg3.location
  resource_group_name = azurerm_resource_group.rg3.name

  ip_configuration { 
    name                          = "ipconfig1"
    subnet_id                     = local.subnet_ids_mex[count.index]
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.public_ip_mex[count.index].id
  }
}

resource "azurerm_network_interface_security_group_association" "nic_nsg_mex" {
  count = length(local.subnet_ids_mex)

  network_interface_id      = azurerm_network_interface.nic_mex[count.index].id
  network_security_group_id = azurerm_network_security_group.nsg_mex.id
}

resource "azurerm_windows_virtual_machine" "winvm_mex" {
  count = length(local.subnet_ids_mex)

  name                = lower(replace(var.vm_names_mex[count.index], "-", ""))
  resource_group_name = azurerm_resource_group.rg3.name
  location            = azurerm_resource_group.rg3.location
  size                = "Standard_B1s"

  admin_username = var.admin_username
  admin_password = var.admin_password

  network_interface_ids = [
    azurerm_network_interface.nic_mex[count.index].id
  ]

  os_disk {
    name                 = "osdisk-mex-${count.index + 1}"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }
}

#4 Firewall

resource "azurerm_public_ip" "firewall_pip_mex" {
  name                = "pip-fw-mex"
  location            = azurerm_resource_group.rg3.location
  resource_group_name = azurerm_resource_group.rg3.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_firewall" "firewall_mex" {
  name                = "fw-mex"
  location            = azurerm_resource_group.rg3.location
  resource_group_name = azurerm_resource_group.rg3.name
  sku_name            = "AZFW_VNet"
  sku_tier            = "Basic"
  
  #Associate the firewall policy to the Firewall
  firewall_policy_id = azurerm_firewall_policy.fw_policy_mex.id

  ip_configuration {
    name                 = "fw-mex-ipconfig"
    subnet_id            = azurerm_subnet.firewall_subnet_mex.id
    public_ip_address_id = azurerm_public_ip.firewall_pip_mex.id
  }
}

#Creation of the Firewall policy associated to the Firewall at line 318
resource "azurerm_firewall_policy" "fw_policy_mex" {
  name                = "fw-policy-mex"
  resource_group_name = azurerm_resource_group.rg3.name
  location            = azurerm_resource_group.rg3.location
}

#Creation of Rules for the Firewall
resource "azurerm_firewall_policy_rule_collection_group" "fw_policy_rules_mex" {
  name               = "fw-policy-rules-mex"
  firewall_policy_id = azurerm_firewall_policy.fw_policy_mex.id
  priority           = 100

  network_rule_collection {
    name     = "allow-spoke-to-spoke"
    priority = 100
    action   = "Allow"

    rule {
      name                  = "allow-cus-to-ncus"
      protocols             = ["Any"]
      source_addresses      = ["10.0.2.0/24"]
      destination_addresses = ["10.1.2.0/24"]
      destination_ports     = ["*"]
    }

    rule {
      name                  = "allow-ncus-to-cus"
      protocols             = ["Any"]
      source_addresses      = ["10.1.2.0/24"]
      destination_addresses = ["10.0.2.0/24"]
      destination_ports     = ["*"]
    }
  }
}


# Route table CUS-MEX

resource "azurerm_route_table" "rt_cus" {
  name                = "rt-cus"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

#Associate the Subnet that I want from the Spoke to the Route table
resource "azurerm_subnet_route_table_association" "cus_backend1_rt" {
  subnet_id      = azurerm_subnet.subnet_backend1_cus.id
  route_table_id = azurerm_route_table.rt_cus.id
}
#Route Configuration 
resource "azurerm_route" "route_to_firewall_cus_mex_ncus" {
  name                   = "route-fw-cus_mex_ncus"
  resource_group_name    = azurerm_resource_group.rg.name
  route_table_name       = azurerm_route_table.rt_cus.name

  address_prefix         = "10.1.2.0/24"

  next_hop_type          = "VirtualAppliance"

  next_hop_in_ip_address = azurerm_firewall.firewall_mex.ip_configuration[0].private_ip_address
}

# Route table NCUS-MEX

resource "azurerm_route_table" "rt_ncus" {
  name                = "rt-ncus"
  location            = azurerm_resource_group.rg2.location
  resource_group_name = azurerm_resource_group.rg2.name
}

resource "azurerm_subnet_route_table_association" "ncus_backend1_rt" {
  subnet_id      = azurerm_subnet.subnet_backend1_ncus.id
  route_table_id = azurerm_route_table.rt_ncus.id
}

resource "azurerm_route" "route_to_firewall_ncus_mex_cus" {
  name                   = "route-fw-ncus_mex_cus"
  resource_group_name    = azurerm_resource_group.rg2.name
  route_table_name       = azurerm_route_table.rt_ncus.name

  address_prefix         = "10.0.2.0/24"

  next_hop_type          = "VirtualAppliance"

  next_hop_in_ip_address = azurerm_firewall.firewall_mex.ip_configuration[0].private_ip_address

}

# Storage account

resource "azurerm_storage_account" "storage_mex" {
  name                     = "storagemex1"
  resource_group_name      = azurerm_resource_group.rg3.name
  location                 = azurerm_resource_group.rg3.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  public_network_access_enabled = false
}
#  Creation of Private Endpoint accessible only by the subnet_frontend_mex 
resource "azurerm_private_endpoint" "storage_pe_mex" {
  name                = "pe-storage-mex"
  location            = azurerm_resource_group.rg3.location
  resource_group_name = azurerm_resource_group.rg3.name
  subnet_id           = azurerm_subnet.subnet_frontend_mex.id
#Connection to the file share
  private_service_connection {
    name                           = "psc-storage-mex"
    private_connection_resource_id = azurerm_storage_account.storage_mex.id
    subresource_names              = ["file"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name = "storage-file-dns-zone-group"

    private_dns_zone_ids = [
      azurerm_private_dns_zone.private_dns_sta_mex.id
    ]
  }
}

#Creation of the file share 
resource "azurerm_storage_share" "fileshare_mex" {
  name               = "files-mexico"
  storage_account_name = azurerm_storage_account.storage_mex.name
  quota              = 50
}

# Storage account rules to allow access only to subnet_frontend1_cus- Service Endpoint

#resource "azurerm_storage_account_network_rules" "storage_rules_cus" {
#  storage_account_id = azurerm_storage_account.storage_mex.id
#
#  default_action = "Deny"

#  virtual_network_subnet_ids = [
#    azurerm_subnet.subnet_frontend_cus.id
#  ]
#
#  bypass = ["AzureServices"]
#}

# Private DNS Zone for Vnet Mexico

# Private DNS Zone for Storage account - MEX VNet
resource "azurerm_private_dns_zone" "private_dns_sta_mex" {
  name                = "privatelink.file.core.windows.net"
  resource_group_name = azurerm_resource_group.rg3.name
}

# Link Private DNS Zone to MEX VNet
resource "azurerm_private_dns_zone_virtual_network_link" "private_dns_mex_link" {
  name                  = "link-dns-mex-vnet"
  resource_group_name   = azurerm_resource_group.rg3.name
  private_dns_zone_name = azurerm_private_dns_zone.private_dns_sta_mex.name
  virtual_network_id    = azurerm_virtual_network.vnet_mex.id

  registration_enabled = false
}

# Private DNS Zone for VMs - MEX VNet
resource "azurerm_private_dns_zone" "internal_mex" {
  name                = "internal.mex.local"
  resource_group_name = azurerm_resource_group.rg3.name
}

# Link Private DNS Zone to MEX VNet
resource "azurerm_private_dns_zone_virtual_network_link" "internal_mex_link" {
  name                  = "internal-mex-link"
  resource_group_name   = azurerm_resource_group.rg3.name
  private_dns_zone_name = azurerm_private_dns_zone.internal_mex.name
  virtual_network_id    = azurerm_virtual_network.vnet_mex.id

  registration_enabled = true
}