"""Shared authentication helpers for the Household Tracker."""

from functools import wraps

from flask import current_app
from flask_login import login_required


def auth_required(func):
    """Require an authenticated session unless AUTH_DISABLED is set.

    When the app config flag AUTH_DISABLED is true (intended for a trusted
    home network behind a reverse proxy), the login check is skipped.
    Otherwise this behaves exactly like flask_login's login_required.
    """
    login_enforced = login_required(func)

    @wraps(func)
    def wrapper(*args, **kwargs):
        if current_app.config.get("AUTH_DISABLED"):
            return func(*args, **kwargs)
        return login_enforced(*args, **kwargs)

    return wrapper
