#   -------------------------------------------------------------
#   Salt — Provision a small local network
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
#   Project:        Wynter
#   Created:        2017-11-19
#   License:        Trivial work, not eligible to copyright
#   -------------------------------------------------------------

#   -------------------------------------------------------------
#   Desktop environment
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

desktop_environment:
  pkg.installed:
    - pkgs:
        - guake
        {% if grains['os'] == 'FreeBSD' %}
        - gnome3
        - xorg
        {% endif %}

desktop_browsers:
  pkg.installed:
    - pkgs:
        - chromium
        - firefox

desktop_applications:
  pkg.installed:
    - pkgs:
        - calibre
        - filezilla
        - gedit
        - stellarium
        - terminator

#   -------------------------------------------------------------
#   Per-user configuration
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

{% if salt["node.has"]("desktop") %}
{% set text_scaling_factor = salt["node.get"]("desktop").get("text-scaling-factor", 1.0) %}
{% for username in pillar["users"] %}

desktop_text_scaling_factor_{{ username }}:
  gnome.settings:
    - name: org.gnome.desktop.interface
    - user: {{ username }}
    - settings:
        text-scaling-factor: {{ text_scaling_factor }}

desktop_disable_donation_reminder_{{ username }}:
  gnome.settings:
    - name: org.gnome.settings-daemon.plugins.housekeeping
    - user: {{ username }}
    - ignore_missing: true
    - settings:
        donation-reminder-enabled: false

{% endfor %}
{% endif %}
