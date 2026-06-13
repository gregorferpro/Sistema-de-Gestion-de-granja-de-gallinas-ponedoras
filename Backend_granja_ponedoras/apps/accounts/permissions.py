from rest_framework.permissions import BasePermission


def has_role(user, role):
    return bool(user and user.is_authenticated and getattr(user, "role", None) == role)


def is_superuser_role(user):
    return bool(
        user
        and user.is_authenticated
        and (user.is_superuser or getattr(user, "role", None) == "SUPERUSER")
    )


class IsSuperUserRole(BasePermission):
    def has_permission(self, request, view):
        return is_superuser_role(request.user)


class IsOperatorRole(BasePermission):
    def has_permission(self, request, view):
        return has_role(request.user, "OPERATOR")


class IsClientRole(BasePermission):
    def has_permission(self, request, view):
        return has_role(request.user, "CLIENT")


class IsSuperUserOrOperator(BasePermission):
    def has_permission(self, request, view):
        return is_superuser_role(request.user) or has_role(request.user, "OPERATOR")


class IsOwnerOrSuperUser(BasePermission):
    def has_object_permission(self, request, view, obj):
        user = request.user
        if is_superuser_role(user):
            return True
        if obj == user:
            return True
        if getattr(obj, "user_id", None) == getattr(user, "id", None):
            return True
        client = getattr(obj, "client", None)
        return bool(client and getattr(client, "user_id", None) == getattr(user, "id", None))
