variable "region" {
  description = "AWS region to deploy in."
  type        = string
  default     = "ap-southeast-2"
}

variable "instance_type" {
  description = "EC2 size. t3.small (2 GiB) is comfortable; t3.micro (1 GiB) can work with swap."
  type        = string
  default     = "t3.small"
}

variable "admin_cidr" {
  description = "YOUR public IP in CIDR form, e.g. 203.0.113.25/32. Only this address can SSH in."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && var.admin_cidr != "0.0.0.0/0"
    error_message = "admin_cidr must be a valid CIDR and must NOT be 0.0.0.0/0. Use your own IP/32."
  }
}

variable "ssh_public_key" {
  description = "Contents of your SSH PUBLIC key (ssh-ed25519 AAAA...). Never put a private key here."
  type        = string
}

variable "wireguard_ip" {
  description = "This target's address inside the WireGuard network."
  type        = string
  default     = "10.66.0.11"
}

variable "manager_wireguard_ip" {
  description = "The Wazuh manager's address inside the WireGuard network."
  type        = string
  default     = "10.66.0.1"
}

variable "wazuh_version" {
  description = "Wazuh major.minor to install on the agent. MUST NOT be newer than your manager (agents cannot be newer)."
  type        = string
  default     = "4.14"
}

variable "lockdown_egress" {
  description = "false = outbound open (needed while installing). true = block almost all outbound so a hijacked box cannot attack others. Flip to true after setup is finished."
  type        = bool
  default     = false
}

variable "budget_email" {
  description = "Optional: email for a monthly cost alert. Leave empty to skip."
  type        = string
  default     = ""
}

variable "monthly_budget_usd" {
  description = "Monthly budget used for the optional cost alert."
  type        = number
  default     = 25
}

variable "ami_id" {
  description = "Optional AMI override. Empty = latest Ubuntu 24.04 LTS from Canonical."
  type        = string
  default     = ""
}
