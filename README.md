      ___ ___             __
     |   Y   .--.--.-----|  |_.-----.----.
     |.  |   |  |  |     |   _|  -__|   _|
     |. / \  |___  |__|__|____|_____|__|
     |:      |_____|
     |::.|:. |        Dereckson's states
     `--- ---'        for a workstation.

This state root configuration allows maintaining workstation
details like the eid in Chromium installation automatically.

Structure
=========

States are organized in roles and units:
  - a role defines high-level system identities or purposes
  - a unit is a set of states to deploy a configuration

Directories follow the `roles/<role name>/<unit name>` structure.

Roles
=====

* core: units for every machine, workstation or not
* cygwin-workstation: Windows workstation
* fedora-dev: development of RPM packages
* workstation: a dev/ssh/browser machine used as a workstation

Set up a new machine
====================

For a primary server or self-contained installation:

1. Include it in the pillar data if needed (e.g., declare a laptop)
2. Symlink your local copy of this repository to /srv/salt
3. Run `salt-call --local saltutil.sync_all` to sync the custom execution
   modules (`_modules/`) and states (`_states/`).

For Docker units such as Ollama and Navidrome, install the Docker bindings
and states on Salt 3008 and later with `salt-pip install docker saltext-dockermod`.

Servers
=======

Wynter salt states aren't intended for servers but for workstations.

To get a comprehensive dev environment for remote dev servers,
check https://devcentral.nasqueron.org/diffusion/OPS/ devserver
role maintained by the Nasqueron open source project.
