plugin "rts" {
  enabled = true
  version = "0.1.0"
  source  = "github.com/drewmullen/tflint-ruleset-rts"
}

rule "rts_prevent_provisioners" {
  enabled = true
}

rule "rts_allowed_providers" {
  enabled = true
  allowed = ["aws", "azurerm", "tls"]  # Only allow AWS, Azure, and TLS providers
}