# Overview

This is a hands-on example of using the pre-plan hooks in a TFC agent to execute tflint against a set of terraform configuration. 

# The Problem 
It is possible with certain datasources in Terraform to expose sensitive environment variables from the HCP Terraform Agent environment. 

Take for example the `external` datasource. A user can use this to execute any command on the host running the terraform `init|plan|apply` commands. While this can be useful, it also allows the user to run a command such as `env`. This will print all the environment variables available to the agent, including some sensitive values. 

Traditionally, the way to prevent using a certain datasource would be with Sentinel rules, however those rules are evaluated _post_ plan. This means that the `external` datasource could print sensitive values _during_ plan and those values would be displayed even before Sentinel is executed. 

# A solution
One solution to this problem is to prevent the use of certain datasources even before a _plan_ is run using the pre-plan hooks available to us within a custom HCP Terraform agent. This example is using a pre-plan hook to execute `tflint` to perform the checks against the terraform code.


# Tutorial
## Building the custom HCP Terraform agent

Clone the repository.
```
git clone git@github.com:chrisdola/custom-tfc-agent-with-tflint-hook.git
```

CD into the tfc-agent directory.

```
cd tfc-agent
```

#### .tflint.hcl

This is the file `tflint` is using to apply specific rulesets. There are two included in this example:
- rts_prevent_provisioners: Prevents any provisioner blocks.
- rts_allowed_providers: Enforces a pre-defined set of providers. 


```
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
```

Any terraform code being evaluated that breaks these rules will result in tflint exiting with an error. This is then passed to the pre-plan hook which causes the run to exit. 


#### hooks\terraform-pre-plan
The agent will execute this hook _before_ plan is run against the terraform configuration. It is a simple bash script. 


```
#!/bin/bash
echo "Running tflint"
cp /home/tfc-agent/.tflint.hcl .
tflint --init
tflint
[[ $? -eq 0 ]] && echo "No tflint violations found"
```

### Build the agent

```
docker build -t tfc-agent-custom:hooks .
```

### Run the agent
Replace your agent token/name before running the command. 


```
docker run -e TFC_AGENT_TOKEN=<token> -e TFC_AGENT_NAME=<agent-name> -e \
  tfc-agent-custom:hooks
```
> [!NOTE] 
> If you don't already have an agent name/token, steps to configure that can be found [here](https://developer.hashicorp.com/terraform/cloud-docs/agents/agent-pools). 

## 


## Test the custom agent

CD into the hook-test-workspace directory.

```
cd tfc-agent
```

Update main.tf with your org/workspace names.

```
    ...
    ## Replace with your organization name
    organization = "chrisl"

    workspaces {
      ## Replace with your workspace name
      name = "hooks-test"
    }
    ...
```
> [!NOTE] 
> Make sure your workspace is configured to use the custom agent. 

### Run terraform init & plan
```
terraform init
```


```
% terraform plan
Running plan in HCP Terraform. Output will stream here. Pressing Ctrl-C
will stop streaming the logs, but will not stop the plan running remotely.

Preparing the remote plan...

Waiting for the plan to start...

Terraform v1.13.3
on linux_arm64
Executing pre-plan hook...
Running tflint
Installing "rts" plugin...
No signing key configured. Set "signing_key" to verify that the release is signed by the plugin developer
Installed "rts" (source: github.com/drewmullen/tflint-ruleset-rts, version: 0.1.0)
1 issue(s) found:

Error: Data source uses provider 'external' which is not allowed. Allowed providers: [aws, azurerm, tls] (rts_allowed_providers)

  on main.tf line 21:
  21: data "external" "env" {

Reference: https://developer.hashicorp.com/terraform/language/providers

Operation failed: pre-plan hook failed (exit 1)
```

Take note of the error message. This is straight from `tflint`.
```
Error: Data source uses provider 'external' which is not allowed. Allowed providers: [aws, azurerm, tls] (rts_allowed_providers)

  on main.tf line 21:
  21: data "external" "env" {
```

### Test with no rule violations
Comment out the data and output blocks from the main.tf. 

Run `terraform plan` again. You'll notice that the pre-plan hook still executed and printed `No tflint violations found` since no rules failed.

```
% terraform plan
Running plan in HCP Terraform. Output will stream here. Pressing Ctrl-C
will stop streaming the logs, but will not stop the plan running remotely.

Preparing the remote plan...

Waiting for the plan to start...

Terraform v1.13.3
on linux_arm64
Executing pre-plan hook...
Running tflint
Installing "rts" plugin...
No signing key configured. Set "signing_key" to verify that the release is signed by the plugin developer
Installed "rts" (source: github.com/drewmullen/tflint-ruleset-rts, version: 0.1.0)
No tflint violations found
Initializing plugins and modules...

No changes. Your infrastructure matches the configuration.
```


# References

- [Custom HCPT Agent Hooks](https://developer.hashicorp.com/terraform/cloud-docs/agents/hooks)
- [tflint](https://github.com/terraform-linters/tflint) 
