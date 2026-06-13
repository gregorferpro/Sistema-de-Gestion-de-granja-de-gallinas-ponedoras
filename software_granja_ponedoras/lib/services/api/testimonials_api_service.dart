import '../../models/public_testimonial.dart';
import 'api_client.dart';

class TestimonialsApiService {
  const TestimonialsApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<PublicTestimonial>> getPublicTestimonials() async {
    final response = await _apiClient.get('/public/testimonials/');
    final items = _extractList(response);

    return items
        .map(
          (item) => PublicTestimonial.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<PublicTestimonial> createPublicTestimonial({
    required String nombre,
    required String comentario,
  }) async {
    final response = await _apiClient.post(
      '/public/testimonials/',
      body: {'nombre': nombre.trim(), 'comentario': comentario.trim()},
    );

    return PublicTestimonial.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['results'] is List) {
      return response['results'] as List;
    }
    return const [];
  }
}


