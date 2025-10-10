#!/bin/bash
env | jq -R -s 'split("\n") | map(select(length > 0)) | map(split("=") | {(.[0]): (.[1:] | join("="))}) | add'