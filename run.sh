#!/bin/bash
set -e
cd "$(dirname "$0")"
source ./sdk-env.sh
OS_ACTIVITY_MODE=disable swift run
