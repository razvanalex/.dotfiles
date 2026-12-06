#!/bin/sh
# Session env for GUI apps and user units. ssh shells get the same value from
# common/zsh/.zshenv; keep the two in sync.

cache=/mnt/data/razvanalex-local/huggingface
[ -d "$cache" ] && echo "HF_HOME=$cache"
