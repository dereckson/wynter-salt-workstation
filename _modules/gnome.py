#   -------------------------------------------------------------
#   Salt — GNOME execution module
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
#   Project:        Wynter
#   License:        BSD-2-Clause
#   -------------------------------------------------------------

"""Read and write GNOME preferences in a user's desktop session."""

import ast
import os

from salt.exceptions import CommandExecutionError
from salt.utils.path import which

__func_alias__ = {"set_": "set"}


def __virtual__():
    if not which("gsettings"):
        return False, "The GNOME module requires gsettings."
    return True


def _gsettings(action, schema, key, user, *args):
    # Keep diagnostics for unavailable keys independent of the desktop locale.
    env = {"LC_ALL": "C"}
    runas = None
    if user is not None:
        info = __salt__["user.info"](user)
        if not info:
            raise CommandExecutionError(f"Unknown user: {user}")

        uid = info["uid"]
        if uid != os.geteuid():
            runas = user
        run = "/var/run" if __grains__["os_family"] == "FreeBSD" else "/run"
        runtime_dir = f"{run}/user/{uid}"
        env["XDG_RUNTIME_DIR"] = runtime_dir
        env["DBUS_SESSION_BUS_ADDRESS"] = f"unix:path={runtime_dir}/bus"

    result = __salt__["cmd.run_all"](
        ["gsettings", action, schema, key, *args],
        runas=runas,
        env=env,
        python_shell=False,
        ignore_retcode=True,
    )
    if result["retcode"]:
        error = result["stderr"].strip()
        if action == "get" and error.startswith(("No such schema ", "No such key ")):
            return None
        raise CommandExecutionError(
            f"gsettings {action} {schema} {key} failed: {error}"
        )
    return result["stdout"]


def get_gsetting(schema, key, user=None):
    """
    Return a GNOME preference, or None if the schema or key is unavailable.

    .. code-block:: bash

        salt '*' gnome.get org.gnome.desktop.interface text-scaling-factor user=alice
    """
    value = _gsettings("get", schema, key, user)
    if value is None:
        return None
    if value in ("true", "false"):
        return value == "true"

    # GVariant annotates some integers and empty string arrays with their type.
    if value.startswith(
        ("byte ", "int16 ", "uint16 ", "uint32 ", "int64 ", "uint64 ", "@as ")
    ):
        value = value.split(" ", 1)[1]
    try:
        return ast.literal_eval(value)
    except (SyntaxError, ValueError) as exc:
        raise CommandExecutionError(
            f"Unsupported GVariant value for {schema} {key}: {value}"
        ) from exc


def set_gsetting(schema, key, value, user=None):
    """
    Set a boolean, number, string or string array in a GNOME schema.

    .. code-block:: bash

        salt '*' gnome.set org.gnome.desktop.interface text-scaling-factor 1.25 user=alice
    """
    if isinstance(value, bool):
        encoded = "true" if value else "false"
    elif isinstance(value, (str, int, float)) or (
        isinstance(value, list) and all(isinstance(item, str) for item in value)
    ):
        encoded = repr(value)
    else:
        raise CommandExecutionError(f"Unsupported value for {schema} {key}: {value!r}")

    _gsettings("set", schema, key, user, encoded)
    # dconf can warn about a failed write while gsettings still exits successfully.
    if get_gsetting(schema, key, user) != value:
        raise CommandExecutionError(f"GNOME did not save {schema} {key}")
    return True
