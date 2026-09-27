#   -------------------------------------------------------------
#   Salt — Provision Node.js
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
#   Project:        Wynter
#   License:        Trivial work, not eligible to copyright
#   -------------------------------------------------------------

# Fedora 42 ships nodejs18, nodejs20, nodejs22 and nodejs24.
# nodejs26 exists in Fedora 45 and in Copr builds for Fedora 43+,
# but not for this release. NodeSource publishes a distro-independent
# 26.x repository that works on Fedora.

{% if grains['os'] == 'Fedora' %}

nodesource-nodejs:
  pkgrepo.managed:
    - humanname: Node.js Packages for Linux RPM based distros - {{ grains['cpuarch'] }}
    - baseurl: https://rpm.nodesource.com/pub_26.x/nodistro/nodejs/{{ grains['cpuarch'] }}
    - gpgcheck: 1
    - gpgkey: https://rpm.nodesource.com/gpgkey/ns-operations-public.key
    - enabled: 1
    - priority: 9
    - module_hotfixes: 1

# NodeSource's nodejs package ships npm. Fedora's nodejs-npm and
# nodejs-full-i18n pin the distro build and are removed by dnf
# (--allowerasing) as part of this upgrade.
nodejs26:
  pkg.latest:
    - name: nodejs
    - fromrepo: nodesource-nodejs
    - refresh: True
    - require:
      - pkgrepo: nodesource-nodejs

{% endif %}
