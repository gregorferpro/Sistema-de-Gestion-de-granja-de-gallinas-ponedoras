import '../../core/constants/app_constants.dart';
import '../../models/egg_inventory.dart';

class MockDataService {
  Future<List<EggInventory>> fetchEggProducts() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));

    return const [
      EggInventory(
        id: 1,
        categoria: 'FIRST',
        stockActual: 820,
        stockMinimo: 160,
        precioPublico: 32.00,
        precioPorMaple: 32.00,
        precioPorPaquete: 320.00,
        availableMaples: 27,
        availablePackages: 2,
        maxMaplesAllowed: 27,
        maxPackagesAllowed: 2,
        activo: true,
        disponible: true,
        categoriaHuevoLabel: 'Primera',
        estadoLabel: 'Disponible',
      ),
      EggInventory(
        id: 2,
        categoria: 'SECOND',
        stockActual: 520,
        stockMinimo: 140,
        precioPublico: 28.00,
        precioPorMaple: 28.00,
        precioPorPaquete: 280.00,
        availableMaples: 17,
        availablePackages: 1,
        maxMaplesAllowed: 17,
        maxPackagesAllowed: 1,
        activo: true,
        disponible: true,
        categoriaHuevoLabel: 'Segunda',
        estadoLabel: 'Disponible',
      ),
      EggInventory(
        id: 3,
        categoria: 'THIRD',
        stockActual: 360,
        stockMinimo: 120,
        precioPublico: 24.00,
        precioPorMaple: 24.00,
        precioPorPaquete: 240.00,
        availableMaples: 12,
        availablePackages: 1,
        maxMaplesAllowed: 12,
        maxPackagesAllowed: 1,
        activo: true,
        disponible: true,
        categoriaHuevoLabel: 'Tercera',
        estadoLabel: 'Disponible',
      ),
      EggInventory(
        id: 4,
        categoria: 'EXTRA',
        stockActual: 210,
        stockMinimo: 80,
        precioPublico: 36.00,
        precioPorMaple: 36.00,
        precioPorPaquete: 360.00,
        availableMaples: 7,
        availablePackages: 0,
        maxMaplesAllowed: 7,
        maxPackagesAllowed: 0,
        activo: true,
        disponible: true,
        categoriaHuevoLabel: 'Extra',
        estadoLabel: 'Disponible',
      ),
      EggInventory(
        id: 5,
        categoria: 'CRACKED',
        stockActual: 95,
        stockMinimo: 60,
        precioPublico: 15.00,
        precioPorMaple: 15.00,
        precioPorPaquete: 150.00,
        availableMaples: 3,
        availablePackages: 0,
        maxMaplesAllowed: 3,
        maxPackagesAllowed: 0,
        activo: true,
        disponible: true,
        categoriaHuevoLabel: 'Picado',
        estadoLabel: 'Poco stock',
      ),
    ];
  }

  Future<List<String>> fetchEggCategories() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return AppConstants.eggCategories;
  }
}

