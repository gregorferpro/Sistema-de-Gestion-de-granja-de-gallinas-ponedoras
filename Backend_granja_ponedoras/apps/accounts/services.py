"""
Google OAuth service for handling Google ID token validation and user creation/update.
"""
from typing import Any, Dict, Optional

from django.contrib.auth import get_user_model
from google.auth.transport import requests
from google.oauth2 import id_token


User = get_user_model()


class GoogleOAuthService:
    """Service for Google OAuth operations."""

    def __init__(self, google_client_id: str):
        """Initialize with Google client ID."""
        self.google_client_id = google_client_id

    def verify_id_token(self, id_token_str: str) -> Optional[Dict[str, Any]]:
        """
        Verify Google ID token and return decoded payload.

        Args:
            id_token_str: ID token from Google Sign-In

        Returns:
            Decoded token payload if valid, None otherwise
        """
        if not self.google_client_id:
            raise ValueError("GOOGLE_CLIENT_ID is not configured")

        try:
            payload = id_token.verify_oauth2_token(
                id_token_str, requests.Request(), self.google_client_id
            )

            # Verify token is for this application
            if payload.get("aud") != self.google_client_id:
                return None

            # Extra safety: token must be issued by Google identity service.
            issuer = payload.get("iss")
            if issuer not in {"accounts.google.com", "https://accounts.google.com"}:
                return None

            # Extra safety: verified email only.
            if not payload.get("email_verified", False):
                return None

            return payload
        except Exception:
            return None

    def get_or_create_user_from_google(
        self, google_payload: Dict[str, Any]
    ) -> tuple[User, bool]:
        """
        Get or create user from Google token payload.

        Args:
            google_payload: Decoded Google token payload

        Returns:
            Tuple of (User, created) where created is True if user was created
        """
        email = google_payload.get("email")
        given_name = google_payload.get("given_name", "")
        family_name = google_payload.get("family_name", "")
        display_name = google_payload.get("name", "")

        if not email:
            raise ValueError("Email not provided in Google token")

        def ensure_client_profile(target_user: User) -> None:
            try:
                from apps.clients.models import Client

                existing_profile = Client.objects.filter(user=target_user).first()
                if existing_profile is not None:
                    updates = []
                    if not existing_profile.email and email:
                        existing_profile.email = email
                        updates.append("email")
                    if not existing_profile.name:
                        existing_profile.name = (
                            display_name.strip()
                            or f"{given_name} {family_name}".strip()
                            or target_user.get_full_name()
                            or email
                        )
                        updates.append("name")
                    if updates:
                        existing_profile.save(update_fields=updates + ["updated_at"])
                    return

                Client.objects.create(
                    user=target_user,
                    name=display_name.strip()
                    or f"{given_name} {family_name}".strip()
                    or target_user.get_full_name()
                    or email,
                    email=email,
                    phone="",
                    address="",
                    client_type=Client.ClientType.FINAL_CONSUMER,
                )
            except ImportError:
                return

        # Try to get existing user by email
        try:
            user = User.objects.get(email=email)
            ensure_client_profile(user)
            return user, False
        except User.DoesNotExist:
            pass

        # Create new user
        # Generate username from email (remove domain)
        username_base = email.split("@")[0]
        username = username_base
        counter = 1

        # Ensure unique username
        while User.objects.filter(username=username).exists():
            username = f"{username_base}{counter}"
            counter += 1

        user = User.objects.create_user(
            username=username,
            email=email,
            first_name=given_name,
            last_name=family_name,
            role=User.Role.CLIENT,  # Google sign-ups are clients by default
            is_active=True,
        )
        if not user.has_usable_password():
            # Explicit for clarity in Google-created users.
            user.set_unusable_password()
            user.save(update_fields=["password"])
        ensure_client_profile(user)

        return user, True
