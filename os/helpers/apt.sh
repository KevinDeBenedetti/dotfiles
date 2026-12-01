#!/usr/bin/env bash
# apt installs that never stop on a prompt, for the Debian scripts.
# Sourced, never executed.
#
# DEBIAN_FRONTEND (exported by os/debian/init.sh, carried by $SUDO) silences
# debconf. These dpkg options answer the other prompt: a packaged config file
# changed locally (ufw's, fail2ban's, crowdsec's on a re-run, the SSH server's
# by cloud-init) keeps the local version.
APT_KEEP_CONF=(-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

# apt_install [apt-get option…] PACKAGE… — install without recommends, through
# $SUDO, keeping the local config files.
apt_install() {
  ${SUDO:-} apt-get install -y --no-install-recommends "${APT_KEEP_CONF[@]}" "$@"
}
