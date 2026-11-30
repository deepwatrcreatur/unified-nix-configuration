# den/aspects/service-gatus.nix
# Automated fleet status dashboard aspect (Gatus)
{ ... }:
{ lib, ... }:
{
  imports = [
    ../../modules/nixos/services/gatus-inventory.nix
  ];

  services.gatus-inventory = {
    enable = true;
    address = "0.0.0.0";
    openFirewall = true;
    # WHY: Monitor emerald's CI services (Buildbot master+workers and NixCI safe
    # worker VM) directly on the LAN so regressions or omitted services during
    # rebuilds surface immediately on status.deepwatercreature.com.
    customEndpoints = [
      {
        name = "Buildbot CI (emerald)";
        group = "CI & Build Infrastructure";
        url = "http://10.10.11.55/api/v2/workers";
        headers = {
          Host = "ci.deepwatercreature.com";
        };
        interval = "60s";
        conditions = [
          "[STATUS] == 200"
          "[BODY].meta.total > 0"
          "[BODY] == pat(*connected_to*masterid*)"
        ];
      }
      {
        name = "NixCI Worker (emerald-worker-1)";
        group = "CI & Build Infrastructure";
        url = "http://10.10.11.55/health/nix-ci-worker";
        headers = {
          Host = "ci.deepwatercreature.com";
        };
        interval = "60s";
        conditions = [
          "[STATUS] == 200"
          "[BODY].active == true"
        ];
      }
    ];
  };

  # When running inside an unprivileged Proxmox LXC container, DynamicUser=true
  # prevents opening raw ICMP sockets. Running as root in the container user namespace
  # retains raw socket capabilities for ICMP ping checks.
  systemd.services.gatus.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = lib.mkForce "root";
    Group = lib.mkForce "root";
  };
}
