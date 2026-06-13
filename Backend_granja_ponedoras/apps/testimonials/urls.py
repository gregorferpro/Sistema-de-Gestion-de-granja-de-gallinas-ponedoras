from django.urls import path

from .views import PublicTestimonialListCreateAPIView


urlpatterns = [
    path("", PublicTestimonialListCreateAPIView.as_view(), name="public-testimonials"),
]

