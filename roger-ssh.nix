{ config, pkgs, ... }:
let
  hostId = "nix-router";
  account = config.private.user.name;
  revokedKrl = pkgs.runCommand "roger-empty-revoked.krl" { } ''
    ${pkgs.openssh}/bin/ssh-keygen -k -f "$out"
  '';
in
{
  environment.etc = {
    "ssh/roger/privileged-ca.pub" = {
      text = ''
        ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBDKy1s4tqqlcv+UbYUKCY2/OECuYk5H6/8u5y5EvT1DdgOr73ji77NFbwfCbHDTKFhE0VY60O+CPgW480Pvp4es=
      '';
      mode = "0644";
    };
    "ssh/roger/principals/${account}" = {
      text = "${hostId}:${account}\n";
      mode = "0644";
    };
    "ssh/roger/revoked.krl" = {
      source = revokedKrl;
      mode = "0644";
    };
  };

  services.openssh.settings = {
    TrustedUserCAKeys = "/etc/ssh/roger/privileged-ca.pub";
    AuthorizedPrincipalsFile = "/etc/ssh/roger/principals/%u";
    RevokedKeys = "/etc/ssh/roger/revoked.krl";
  };
}
