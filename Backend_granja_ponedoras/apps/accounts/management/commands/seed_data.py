from django.core.management.base import BaseCommand

from scripts.seed_data import run


class Command(BaseCommand):
    help = "Crea usuarios y datos iniciales para desarrollo."

    def handle(self, *args, **options):
        summary = run()
        self.stdout.write(self.style.SUCCESS("Datos iniciales creados correctamente."))
        for item in summary:
            self.stdout.write(f"- {item}")
