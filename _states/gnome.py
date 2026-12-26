#   -------------------------------------------------------------
#   Salt — GNOME state module
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
#   Project:        Wynter
#   License:        BSD-2-Clause
#   -------------------------------------------------------------

"""Manage GNOME preferences with GSettings."""

from salt.exceptions import CommandExecutionError


def settings(name, settings, user=None, ignore_missing=False):
    """
    Manage a mapping of keys in the named schema for the specified user.
    The user defaults to the account running Salt. Set ignore_missing to
    skip keys or schemas unavailable on this GNOME version.

    .. code-block:: yaml

        desktop_interface:
          gnome.settings:
            - name: org.gnome.desktop.interface
            - user: alice
            - settings:
                text-scaling-factor: 1.25
                clock-show-seconds: true
    """
    ret = {"name": name, "result": True, "changes": {}, "comment": ""}
    if not isinstance(settings, dict):
        ret.update(result=False, comment="settings must be a mapping.")
        return ret

    skipped = []
    for key, value in settings.items():
        try:
            current = __salt__["gnome.get_gsetting"](name, key, user=user)
            if current is None:
                if ignore_missing:
                    skipped.append(key)
                    continue
                raise CommandExecutionError(f"Unavailable GNOME setting: {name} {key}")
            if current == value:
                continue

            if not __opts__["test"]:
                __salt__["gnome.set_gsetting"](name, key, value, user=user)
            ret["changes"][key] = {"old": current, "new": value}
        except CommandExecutionError as exc:
            ret.update(result=False, comment=str(exc))
            return ret

    if not ret["changes"]:
        ret["comment"] = "No changes needed."
    elif __opts__["test"]:
        ret.update(result={}, comment="GNOME settings would be updated.")
    else:
        ret["comment"] = "GNOME settings updated."

    if skipped:
        ret["comment"] += f" Skipped unavailable keys: {', '.join(skipped)}."
    return ret
