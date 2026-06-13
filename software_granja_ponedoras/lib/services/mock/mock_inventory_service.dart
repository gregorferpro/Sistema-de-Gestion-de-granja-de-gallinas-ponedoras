import '../../models/egg_inventory.dart';
import 'mock_data_service.dart';

class MockInventoryService {
  final MockDataService _dataService = MockDataService();

  Future<List<EggInventory>> fetchEggInventory() {
    return _dataService.fetchEggProducts();
  }
}
