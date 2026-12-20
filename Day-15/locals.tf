locals {
  name_prefix = "day15-peering"

  primary_vpc_cidr    = "10.0.0.0/16"
  primary_subnet_cidr = "10.0.1.0/24"
  primary_az          = "${var.primary_region}a"

  secondary_vpc_cidr    = "10.1.0.0/16"
  secondary_subnet_cidr = "10.1.1.0/24"
  secondary_az          = "${var.secondary_region}a"

  common_tags = merge(var.tags, {
    Project = "terraform-day15-vpc-peering"
    Managed = "terraform"
  })

  primary_user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y httpd
    systemctl enable --now httpd
    cat <<'HTML' > /var/www/html/index.html
    <h1>Day 15 - Primary VPC (${var.primary_region})</h1>
    <p>CIDR: ${local.primary_vpc_cidr}</p>
    EOF


  secondary_user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y httpd
    systemctl enable --now httpd
    cat <<'HTML' > /var/www/html/index.html
    <h1>Day 15 - Secondary VPC (${var.secondary_region})</h1>
    <p>CIDR: ${local.secondary_vpc_cidr}</p>
    EOF

}
