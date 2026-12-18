locals {
  # Naming & tagging
  project_slug = lower(replace(var.project_name, " ", "-"))
  common_tags  = merge(var.default_tags, var.environment_tags)

  # Safe lookup & collection cleanup
  instance_size = lookup(var.instance_sizes, var.environment, "t3.micro")
  port_list     = toset(split(",", var.allowed_ports))

  # JSON policy / config encoding
  resource_query = jsonencode({
    ResourceTypeFilters = ["AWS::AllSupported"]
    TagFilters = [{
      Key    = "Project"
      Values = [local.project_slug]
    }]
  })
}
