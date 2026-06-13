import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/widgets/app_shell.dart';
import '../../models/public_testimonial.dart';
import '../../services/api/testimonials_api_service.dart';
import 'widgets/client_visuals.dart';

class ClientInfoPage extends StatefulWidget {
  const ClientInfoPage({super.key});

  @override
  State<ClientInfoPage> createState() => _ClientInfoPageState();
}

class _ClientInfoPageState extends State<ClientInfoPage> {
  late Future<List<PublicTestimonial>> _testimonialsFuture;

  @override
  void initState() {
    super.initState();
    _testimonialsFuture = context.read<TestimonialsApiService>().getPublicTestimonials();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client/info',
      title: 'La granja',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoHeader(context),
            const SizedBox(height: 14),
            _buildTestimonials(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [Color(0xFF355F34), Color(0xFF487E45)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Avícola Santiaguito',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Producción fresca, control de calidad y atención para distribuidores, tiendas y consumidor final.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _InfoChip(text: 'Producción diaria'),
              _InfoChip(text: 'Entrega coordinada'),
              _InfoChip(text: 'Múltiples categorías'),
              _InfoChip(text: 'Atención personalizada'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTestimonials(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ClientVisuals.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Testimonios de clientes',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ClientVisuals.textDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _testimonialsFuture = context.read<TestimonialsApiService>().getPublicTestimonials();
                  });
                },
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Recargar',
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<PublicTestimonial>>(
            future: _testimonialsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const Text('No se pudieron cargar testimonios.');
              }

              final testimonials = snapshot.data ?? const <PublicTestimonial>[];
              if (testimonials.isEmpty) {
                return const Text('Aún no hay testimonios activos.');
              }

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: testimonials
                    .take(10)
                    .map(
                      (item) => _TestimonialCard(
                        nombre: item.nombre,
                        comentario: item.comentario,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _TestimonialCard extends StatelessWidget {
  const _TestimonialCard({
    required this.nombre,
    required this.comentario,
  });

  final String nombre;
  final String comentario;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7F3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE8E2D9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            comentario,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: ClientVisuals.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '- $nombre',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: ClientVisuals.primaryDark,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
