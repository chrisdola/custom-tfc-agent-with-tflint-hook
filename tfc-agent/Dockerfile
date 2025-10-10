FROM hashicorp/tfc-agent:latest

USER root
RUN apt install curl && \
    curl -s https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash

USER tfc-agent    
COPY --chown=tfc-agent:tfc-agent ./.tflint.hcl /home/tfc-agent/.tflint.hcl
ADD --chown=tfc-agent:tfc-agent hooks /home/tfc-agent/.tfc-agent/hooks

