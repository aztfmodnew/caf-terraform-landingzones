# Cognitive Servies
variable "cognitive_services" {
  description = "cognitive service configuration objects"
  default = {
    # cognitive_services_account = {}
  }
}

variable "cognitive_services_account" {
  default = {}
}

variable "ai_services" {
  default = {}
}

variable "cognitive_account_customer_managed_key" {
  default = {}
}

variable "cognitive_account_project" {
  default = {}
}

variable "cognitive_deployment" {
  default = {}
}
