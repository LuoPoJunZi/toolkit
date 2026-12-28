#!/usr/bin/env bash
set -euo pipefail

# Module IP helper delegating to core/firewall.sh.

luopo_system_tools_ip_address() {
  luopo_ip_address "$@"
}
