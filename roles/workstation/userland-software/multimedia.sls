#   -------------------------------------------------------------
#   Salt — Provision a small local network
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
#   Project:        Wynter
#   License:        Trivial work, not eligible to copyright
#   -------------------------------------------------------------

{% from "map.jinja" import packages, packages_prefixes, services with context %}

#   -------------------------------------------------------------
#   General multimedia software
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

multimedia:
  pkg.installed:
    - pkgs:
      - rhythmbox
      - pulseaudio-utils
      - vlc

#   -------------------------------------------------------------
#   Logitech G560
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

{% if salt['node.has']('g560') %}

g560_led_dependencies:
  pkg.installed:
    - pkgs:
      - {{ packages["python3-usb"] }}
      - {{ packages["python3-gobject"] }}
      - {{ packages_prefixes.python3 }}rpyc

g560_led_repo:
  file.directory:
    - name: /opt/logitech-g560-led
    - dir_mode: 0755
  git.latest:
    - name: https://github.com/mdoyleaz/Logitech-G560-LED-Controller.git
    - branch: master # This doesn't constitute any endorsement of that name
    - target: /opt/logitech-g560-led

/usr/local/bin/g560-led:
  file.managed:
    - mode: 0755
    - contents: |
        #!/bin/sh

        cd /opt/logitech-g560-led
        python3 g560_gui.py

{% if services['manager'] == 'systemd' %}
g560_led_unit:
  file.managed:
    - name: /etc/systemd/system/g560.service
    - source: salt://roles/workstation/userland-software/files/g560.service
    - mode: 0644
  module.run:
    - service.force_reload:
      - name: g560
    - onchanges:
       - file: g560_led_unit

g560_led_running:
  service.running:
    - name: g560
    - enable: true
    - watch:
      - module: g560_led_unit
{% endif %}

{% endif %}

#   -------------------------------------------------------------
#   Streaming media
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

{% if salt["node.get"]("is_multimedia_server") %}
{% set navidrome_uid = 9004 %}
{% set selinux = grains.get("selinux", {}).get("enabled") %}

navidrome:
  group.present:
    - gid: {{ navidrome_uid }}
  user.present:
    - uid: {{ navidrome_uid }}
    - gid: {{ navidrome_uid }}
    - createhome: False
    - shell: /usr/bin/nologin
    - require:
      - group: navidrome

/srv/docker/navidrome/data:
  file.directory:
    - makedirs: True
    - user: navidrome
    - group: navidrome
    - mode: 750
    - require:
      - user: navidrome

{% if selinux %}
# Let Navidrome read unlabeled ZFS files without relabeling the library.
/etc/selinux/navidrome_container.cil:
  file.managed:
    - source: salt://roles/workstation/userland-software/files/navidrome/navidrome_container.cil
  cmd.run:
    - name: semodule -i /usr/share/udica/templates/base_container.cil /etc/selinux/navidrome_container.cil
    - unless: |
        hash=$(sha256sum /etc/selinux/navidrome_container.cil | cut -d' ' -f1)
        semodule -l -m | grep -Fx "navidrome_container sha256:$hash"
{% endif %}

navidrome_docker_image:
  docker_image.present:
    - name: navidrome/navidrome:latest

navidrome_docker_container:
  docker_container.running:
    - name: navidrome
    - image: navidrome/navidrome:latest
    - user: "{{ navidrome_uid }}:{{ navidrome_uid }}"
    - detach: True
    - restart_policy: unless-stopped
    - environment:
        ND_ENABLEINSIGHTSCOLLECTOR: "false"
    {% if selinux %}
    - security_opt:
      - label=type:navidrome.process
    {% endif %}
    - binds:
      - /srv/docker/navidrome/data:/data:Z
      - "{{ salt["node.get"]("mediatheque:music") }}:/music:ro"
    - port_bindings:
      - 4533:4533

{% endif %}
