from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, status, viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import IsOwnerOrSuperUser, IsSuperUserOrOperator, is_superuser_role

from .models import Client
from .serializers import ClientSerializer


class ClientViewSet(viewsets.ModelViewSet):
    serializer_class = ClientSerializer
    queryset = Client.objects.select_related("user").all().order_by("id")
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["client_type", "user"]
    search_fields = ["name", "phone", "email", "address"]
    ordering_fields = ["id", "name", "created_at"]

    def get_queryset(self):
        if is_superuser_role(self.request.user) or getattr(self.request.user, "role", None) == "OPERATOR":
            return self.queryset
        return self.queryset.filter(user=self.request.user)

    def get_permissions(self):
        if self.action == "me":
            return [IsAuthenticated()]
        if self.action in ["list", "retrieve"]:
            return [IsAuthenticated(), IsOwnerOrSuperUser()]
        return [IsSuperUserOrOperator()]

    @action(detail=False, methods=["get", "patch"], url_path="me")
    def me(self, request):
        user = request.user
        client = Client.objects.filter(user=user).first()

        if client is None:
            if getattr(user, "role", None) == "CLIENT":
                nombre = user.get_full_name().strip() or user.username
                client = Client.objects.create(
                    user=user,
                    name=nombre,
                    email=user.email,
                    phone=getattr(user, "phone", "") or "",
                    client_type=Client.ClientType.FINAL_CONSUMER,
                )
            else:
                return Response(
                    {"detail": "No existe perfil de cliente para este usuario."},
                    status=status.HTTP_404_NOT_FOUND,
                )

        if request.method == "GET":
            serializer = self.get_serializer(client)
            return Response(serializer.data, status=status.HTTP_200_OK)

        serializer = self.get_serializer(
            client,
            data=request.data,
            partial=True,
        )
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data, status=status.HTTP_200_OK)
