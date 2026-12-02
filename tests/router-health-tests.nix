{ pkgs }:
let
  fakeBusctl = pkgs.writeShellScriptBin "busctl" ''
    case "$*" in
      *"GetLinkByName s zero")
        printf '%s\n' '{"type":"io","data":[10,"/org/freedesktop/network1/link/zero"]}'
        ;;
      *"GetLinkByName s populated")
        printf '%s\n' '{"type":"io","data":[6,"/org/freedesktop/network1/link/populated"]}'
        ;;
      *"GetLinkByName s unavailable")
        exit 1
        ;;
      *"/org/freedesktop/network1/link/zero org.freedesktop.network1.DHCPServer Leases")
        printf '%s\n' '{"type":"a(uayayayayt)","data":[]}'
        ;;
      *"/org/freedesktop/network1/link/populated org.freedesktop.network1.DHCPServer Leases")
        printf '%s\n' '{"type":"a(uayayayayt)","data":[[],[]]}'
        ;;
      *)
        exit 1
        ;;
    esac
  '';
in
pkgs.runCommand "router-health-tests"
  {
    nativeBuildInputs = [
      pkgs.bash
      fakeBusctl
      pkgs.jq
      pkgs.shellcheck
    ];
  }
  ''
    shellcheck ${../scripts/collect-router-health.sh}
    test "$(bash ${../scripts/collect-router-health.sh} --dhcp-lease-count zero)" = 0
    test "$(bash ${../scripts/collect-router-health.sh} --dhcp-lease-count populated)" = 2
    if bash ${../scripts/collect-router-health.sh} --dhcp-lease-count unavailable; then
      echo 'unavailable DHCP telemetry was interpreted as a lease count' >&2
      exit 1
    fi
    test -x ${pkgs.bind.dnsutils}/bin/dig
    grep -q 'textfileDirectory = "/var/lib/node-exporter/textfile"' ${../node-exporter.nix}
    grep -q -- '--collector.textfile.directory=' ${../node-exporter.nix}
    grep -q 'PUBLIC_DNS_NAME=home.' ${../node-exporter.nix}
    grep -q 'install -d -m 0755' ${../scripts/collect-router-health.sh}
    grep -q 'DNS_SERVER:-10.13.84.1' ${../scripts/collect-router-health.sh}
    grep -q 'homelab_router_dynamic_dns_record_matches_wan' ${../scripts/collect-router-health.sh}
    grep -q 'homelab_router_dhcp_active_leases' ${../scripts/collect-router-health.sh}
    touch "$out"
  ''
