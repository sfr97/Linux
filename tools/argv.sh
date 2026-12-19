#!/bin/sh
# dump argv received by bash
i=0
for a in "$@"; do i=$((i+1)); echo "ARG$i=[$a]"; done
