# Level 4 Workload configuration.
# Replace <lz_name> and <workload_name> with your Application Landing Zone and workload keys.

landingzone = {
  backend_type        = "azurerm"
  global_settings_key = "<lz_name>_level3"
  level               = "level4"
  key                 = "<workload_name>_level4"
  tfstates = {
    "<lz_name>_level3" = {
      level   = "lower"
      tfstate = "<lz_name>_level3.tfstate"
    }
  }
}
