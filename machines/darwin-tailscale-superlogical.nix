# A second tailscaled, signed in to the Superlogical tailnet, so a Mac can
# reach Superlogical's servers while its system tailscaled stays on the
# personal tailnet. One tailscaled holds only one tailnet at a time.
# Import this from a machine's config.
#
# It runs as the user, in userspace networking mode, so it needs no root
# and makes no network interface, and it doesn't touch the system
# tailscaled or its DNS. In this mode only `tailscale` commands reach the
# tailnet, such as `ssh`, `nc` and `ping`. Plain `ssh`, `curl` or a
# browser don't.
#
# Use it through ts-super, which is the tailscale CLI pointed at
# this daemon. Sign in once on each machine, with the Superlogical
# account:
#
#     ts-super up
#
# Then, for example:
#
#     ts-super status
#     ts-super ssh root@<host>
#
# It uses Tailscale from nixpkgs-unstable, for a newer version than
# stable.
# Its state and log are in ~/.local/state/tailscale-superlogical.
{ config, pkgs, ... }: let
  dir = "/Users/${config.system.primaryUser}/.local/state/tailscale-superlogical";
  socket = "${dir}/tailscaled.sock";
in {
  launchd.user.agents.tailscaled-superlogical = {
    serviceConfig = {
      # --port=0 picks a free UDP port, so it doesn't clash with the
      # system tailscaled on 41641.
      ProgramArguments = [
        "/bin/sh" "-c"
        ''
          /bin/wait4path /nix/store &&
          mkdir -p ${dir} &&
          exec ${pkgs.tailscale-unstable}/bin/tailscaled \
            --tun=userspace-networking \
            --statedir=${dir} \
            --socket=${socket} \
            --port=0
        ''
      ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "${dir}/tailscaled.log";
      StandardErrorPath = "${dir}/tailscaled.log";
    };
  };

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "ts-super" ''
      exec ${pkgs.tailscale-unstable}/bin/tailscale --socket=${socket} "$@"
    '')
  ];
}
