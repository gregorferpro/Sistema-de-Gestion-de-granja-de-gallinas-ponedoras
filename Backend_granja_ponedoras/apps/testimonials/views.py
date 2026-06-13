from rest_framework import generics
from rest_framework.permissions import AllowAny

from .models import Testimonial
from .serializers import TestimonialSerializer


class PublicTestimonialListCreateAPIView(generics.ListCreateAPIView):
    serializer_class = TestimonialSerializer
    permission_classes = [AllowAny]
    pagination_class = None
    queryset = Testimonial.objects.filter(is_active=True).order_by("-created_at")

