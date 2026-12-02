data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

locals {
  ami_id = var.ami_id != "" ? var.ami_id : data.aws_ssm_parameter.ubuntu.value
}

# ---------------------------------------------------------------- network
resource "aws_vpc" "lab" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "soc-lab-vpc" }
}

resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "soc-lab-igw" }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.lab.id
  cidr_block              = "10.20.1.0/24"
  map_public_ip_on_launch = true
  tags                    = { Name = "soc-lab-public" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab.id
  }

  tags = { Name = "soc-lab-public-rt" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# ---------------------------------------------------------------- firewall
# Terraform removes AWS's default allow-all egress rule, so every rule below is explicit.
resource "aws_security_group" "web" {
  name_prefix = "soc-lab-web-"
  description = "Vulnerable web target: public HTTP, admin SSH from one IP, WireGuard"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "soc-lab-web-sg" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id
  description       = "Public web app (the bait)"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "ssh_admin" {
  security_group_id = aws_security_group.web.id
  description       = "Admin SSH, your IP only"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.admin_cidr
}

resource "aws_vpc_security_group_ingress_rule" "wireguard" {
  security_group_id = aws_security_group.web.id
  description       = "WireGuard handshake from the home lab (silent to anyone without the key)"
  ip_protocol       = "udp"
  from_port         = 51820
  to_port           = 51820
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "open" {
  count             = var.lockdown_egress ? 0 : 1
  security_group_id = aws_security_group.web.id
  description       = "Setup mode: all outbound allowed"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# Lockdown: only time sync. WireGuard replies are allowed automatically because
# security groups track the connection that your home lab opened.
resource "aws_vpc_security_group_egress_rule" "ntp" {
  count             = var.lockdown_egress ? 1 : 0
  security_group_id = aws_security_group.web.id
  description       = "Lockdown mode: time sync only"
  ip_protocol       = "udp"
  from_port         = 123
  to_port           = 123
  cidr_ipv4         = "0.0.0.0/0"
}

# ---------------------------------------------------------------- server
resource "aws_key_pair" "admin" {
  key_name_prefix = "soc-lab-"
  public_key      = var.ssh_public_key
}

resource "aws_instance" "web" {
  ami                    = local.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]
  key_name               = aws_key_pair.admin.key_name

  # Deliberately NO iam_instance_profile: a hijacked box must have zero AWS access.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1          # containers cannot reach the metadata service
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  user_data_replace_on_change = true
  # replace(..., "\r", "") removes Windows line endings, which would break scripts on Linux
  user_data = replace(templatefile("${path.module}/user_data.sh.tftpl", {
    compose_b64   = base64encode(replace(file("${path.module}/../../targets/web/docker-compose.yml"), "\r", ""))
    nginx_b64     = base64encode(replace(file("${path.module}/../../targets/web/nginx/nginx.conf"), "\r", ""))
    finish_b64    = base64encode(replace(file("${path.module}/../../scripts/target-finish-setup.sh"), "\r", ""))
    wazuh_version = var.wazuh_version
    wireguard_ip  = var.wireguard_ip
    manager_wg_ip = var.manager_wireguard_ip
  }), "\r", "")

  tags = { Name = "soc-lab-web-target" }
}

# ---------------------------------------------------------------- optional cost alert
resource "aws_budgets_budget" "monthly" {
  count        = var.budget_email == "" ? 0 : 1
  name         = "soc-lab-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_email]
  }
}
