#!/usr/bin/env bash
# apt installs that never stop on a prompt, for the Debian scripts.
# Sourced, never executed.
#
# DEBIAN_FRONTEND=noninteractive silences debconf. apt_install sets it itself,
# whatever $SUDO holds: a setup script run on its own gets SUDO=sudo, which
# drops the variable (env_reset), so `env` sets it again past sudo. These dpkg
# options answer the other prompt: a packaged config file changed locally
# (ufw's, fail2ban's, crowdsec's on a re-run, the SSH server's by cloud-init)
# keeps the local version.
APT_KEEP_CONF=(-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

# apt_install [apt-get option…] PACKAGE… — install without recommends, through
# $SUDO, keeping the local config files.
apt_install() {
  # A plain string, not an array: Bash 3.2 fails on an empty one under set -u.
  local via=""
  [ -n "${SUDO:-}" ] && via="$SUDO env DEBIAN_FRONTEND=noninteractive"
  # shellcheck disable=SC2086 # $via is a command and its arguments, or nothing
  DEBIAN_FRONTEND=noninteractive $via apt-get install -y --no-install-recommends "${APT_KEEP_CONF[@]}" "$@"
}
