import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../services/api_exception.dart';
import '../services/auth_api_service.dart';
import '../services/dashboard_api_service.dart';
import '../services/document_api_service.dart';
import '../services/driver_api_service.dart';
import '../services/maintenance_api_service.dart';
import '../services/session_service.dart';
import '../services/vehicle_api_service.dart';

/// Central state manager for Stark Group VMS.
/// Powers all 10 advanced fleet-management features:
/// 1. Vehicle Document Upload (Cloudinary)
/// 2. Document Expiry Tracking
/// 3. Vehicle Maintenance Management
/// 4. Maintenance History
/// 5. Vehicle Status Management (Active, Inactive, Maintenance)
/// 6. Vehicle Search
/// 7. Filtering, Sorting & Pagination
/// 8. Driver Management
/// 9. Driver-Vehicle Assignment
/// 10. Dashboard & Summary
class VmsState extends ChangeNotifier {
  final AuthApiService _authApiService;
  final VehicleApiService _vehicleApiService;
  final DriverApiService _driverApiService;
  final DocumentApiService _documentApiService;
  final MaintenanceApiService _maintenanceApiService;
  final DashboardApiService _dashboardApiService;
  final SessionService _sessionService;

  bool _isAuthenticated;
  bool _isSessionRestored;
  String _currentUser = '';
  String? _authToken;

  // --- Vehicle State ---
  bool _isLoadingVehicles = false;
  String? _vehiclesError;
  String _searchQuery = '';
  String _statusFilter = 'All'; // 'All', 'Active', 'Inactive', 'Maintenance'
  String _companyFilter = 'All';
  String _typeFilter = 'All';
  String _sortBy = 'vehicleNumber';
  bool _sortAscending = true;
  int _currentPage = 1;
  int _pageSize = 8;
  final List<Vehicle> _vehicles = [];

  // --- Driver State ---
  bool _isLoadingDrivers = false;
  String? _driversError;
  String _driverSearchQuery = '';
  final List<Driver> _drivers = [];
  final List<Driver> _availableDrivers = [];

  // --- Document State ---
  bool _isLoadingDocuments = false;
  String? _documentsError;
  String? _activeDocumentVehicleId;
  final List<VehicleDocument> _currentVehicleDocuments = [];
  final List<VehicleDocument> _expiringDocuments = [];

  // --- Maintenance State ---
  bool _isLoadingMaintenance = false;
  String? _maintenanceError;
  String? _activeMaintenanceVehicleId;
  final List<MaintenanceRecord> _currentVehicleMaintenance = [];
  final List<MaintenanceRecord> _allMaintenanceRecords = [];

  // --- Dashboard State ---
  bool _isLoadingDashboard = false;
  String? _dashboardError;
  DashboardSummary _dashboardSummary = const DashboardSummary();

  VmsState({
    AuthApiService? authApiService,
    VehicleApiService? vehicleApiService,
    DriverApiService? driverApiService,
    DocumentApiService? documentApiService,
    MaintenanceApiService? maintenanceApiService,
    DashboardApiService? dashboardApiService,
    SessionService? sessionService,
    bool initialAuthenticated = false,
  })  : _authApiService = authApiService ?? AuthApiService(),
        _vehicleApiService = vehicleApiService ?? VehicleApiService(),
        _driverApiService = driverApiService ?? DriverApiService(),
        _documentApiService = documentApiService ?? DocumentApiService(),
        _maintenanceApiService = maintenanceApiService ?? MaintenanceApiService(),
        _dashboardApiService = dashboardApiService ?? DashboardApiService(),
        _sessionService = sessionService ?? SessionService(),
        _isAuthenticated = initialAuthenticated,
        _isSessionRestored = initialAuthenticated {
    if (_isAuthenticated) {
      loadAllFleetData();
    } else {
      restoreSession();
    }
  }

  // --- Getters ---
  bool get isAuthenticated => _isAuthenticated;
  bool get isSessionRestored => _isSessionRestored;
  String get currentUser => _currentUser;
  String? get authToken => _authToken;

  // Vehicles
  bool get isLoadingVehicles => _isLoadingVehicles;
  String? get vehiclesError => _vehiclesError;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  String get companyFilter => _companyFilter;
  String get typeFilter => _typeFilter;
  String get sortBy => _sortBy;
  bool get sortAscending => _sortAscending;
  int get currentPage => _currentPage;
  int get pageSize => _pageSize;
  List<Vehicle> get allVehicles => List.unmodifiable(_vehicles);

  // Drivers
  bool get isLoadingDrivers => _isLoadingDrivers;
  String? get driversError => _driversError;
  String get driverSearchQuery => _driverSearchQuery;
  List<Driver> get drivers => List.unmodifiable(_drivers);
  List<Driver> get availableDrivers => List.unmodifiable(_availableDrivers);

  List<Driver> get filteredDrivers {
    if (_driverSearchQuery.trim().isEmpty) return _drivers;
    final q = _driverSearchQuery.trim().toLowerCase();
    return _drivers.where((d) =>
        d.name.toLowerCase().contains(q) ||
        d.licenseNumber.toLowerCase().contains(q) ||
        d.phone.toLowerCase().contains(q) ||
        (d.email != null && d.email!.toLowerCase().contains(q))
    ).toList();
  }

  // Documents
  bool get isLoadingDocuments => _isLoadingDocuments;
  String? get documentsError => _documentsError;
  String? get activeDocumentVehicleId => _activeDocumentVehicleId;
  List<VehicleDocument> get currentVehicleDocuments => List.unmodifiable(_currentVehicleDocuments);
  List<VehicleDocument> get expiringDocuments => List.unmodifiable(_expiringDocuments);

  // Maintenance
  bool get isLoadingMaintenance => _isLoadingMaintenance;
  String? get maintenanceError => _maintenanceError;
  String? get activeMaintenanceVehicleId => _activeMaintenanceVehicleId;
  List<MaintenanceRecord> get currentVehicleMaintenance => List.unmodifiable(_currentVehicleMaintenance);
  List<MaintenanceRecord> get allMaintenanceRecords => List.unmodifiable(_allMaintenanceRecords);

  // Dashboard
  bool get isLoadingDashboard => _isLoadingDashboard;
  String? get dashboardError => _dashboardError;
  DashboardSummary get dashboardSummary => _dashboardSummary;

  // Filtered & Sorted Vehicles
  List<Vehicle> get filteredVehicles {
    var list = _vehicles.where((v) {
      // Status filter
      if (_statusFilter != 'All' && v.status.toLowerCase() != _statusFilter.toLowerCase()) {
        return false;
      }
      // Company filter
      if (_companyFilter != 'All' && v.company != _companyFilter) {
        return false;
      }
      // Type filter
      if (_typeFilter != 'All' && v.type != _typeFilter) {
        return false;
      }
      // Search query (vehicle number, brand, model, company, type, driver name)
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase().trim();
        final matchesNumber = v.vehicleNumber.toLowerCase().contains(q);
        final matchesBrand = v.brand.toLowerCase().contains(q);
        final matchesModel = v.model.toLowerCase().contains(q);
        final matchesCompany = v.company.toLowerCase().contains(q);
        final matchesType = v.type.toLowerCase().contains(q);
        final matchesDriver = v.driverName != null && v.driverName!.toLowerCase().contains(q);
        if (!matchesNumber && !matchesBrand && !matchesModel && !matchesCompany && !matchesType && !matchesDriver) {
          return false;
        }
      }
      return true;
    }).toList();

    // Sorting
    list.sort((a, b) {
      int cmp = 0;
      switch (_sortBy) {
        case 'vehicleNumber':
          cmp = a.vehicleNumber.compareTo(b.vehicleNumber);
          break;
        case 'company':
          cmp = a.company.compareTo(b.company);
          break;
        case 'brand':
          cmp = a.brand.compareTo(b.brand);
          break;
        case 'type':
          cmp = a.type.compareTo(b.type);
          break;
        case 'status':
          cmp = a.status.compareTo(b.status);
          break;
        case 'driver':
          cmp = (a.driverName ?? '').compareTo(b.driverName ?? '');
          break;
        case 'createdAt':
          cmp = a.createdAt.compareTo(b.createdAt);
          break;
        default:
          cmp = a.id.compareTo(b.id);
      }
      return _sortAscending ? cmp : -cmp;
    });

    return list;
  }

  // Paginated Vehicles
  List<Vehicle> get paginatedVehicles {
    final list = filteredVehicles;
    final total = list.length;
    if (total == 0) return [];
    final start = (_currentPage - 1) * _pageSize;
    if (start >= total) {
      _currentPage = 1;
      return list.take(_pageSize).toList();
    }
    final end = (start + _pageSize) > total ? total : (start + _pageSize);
    return list.sublist(start, end);
  }

  int get totalPages {
    final total = filteredVehicles.length;
    if (total == 0) return 1;
    return (total / _pageSize).ceil();
  }

  // Counts
  int get totalCount => _vehicles.length;
  int get activeCount => _vehicles.where((v) => v.isActive).length;
  int get maintenanceCount => _vehicles.where((v) => v.isUnderMaintenance).length;
  int get inactiveCount => _vehicles.where((v) => v.isInactive).length;

  // --- Initial Mass Load ---
  Future<void> loadAllFleetData() async {
    await Future.wait([
      fetchVehicles(),
      fetchDrivers(),
      fetchDashboardSummary(),
      fetchExpiringDocuments(),
      fetchAllMaintenance(),
    ]);
  }

  // --- Session Management ---
  Future<void> restoreSession() async {
    try {
      final session = await _sessionService.getSession();
      if (session != null && session['token'] != null && session['token']!.isNotEmpty) {
        _authToken = session['token'];
        _currentUser = session['user'] ?? '';
        _isAuthenticated = true;
        await loadAllFleetData();
      }
    } catch (_) {
    } finally {
      _isSessionRestored = true;
      notifyListeners();
    }
  }

  Future<void> login(String emailOrUsername, String password) async {
    final response = await _authApiService.login(emailOrUsername, password);
    _authToken = response['token']?.toString();
    _currentUser = (response['emailOrUsername'] ?? emailOrUsername).toString();
    _isAuthenticated = true;

    if (_authToken != null) {
      await _sessionService.saveSession(
        token: _authToken!,
        emailOrUsername: _currentUser,
      );
    }
    notifyListeners();
    await loadAllFleetData();
  }

  void logout() async {
    _isAuthenticated = false;
    _authToken = null;
    _currentUser = '';
    _vehicles.clear();
    _drivers.clear();
    _availableDrivers.clear();
    _currentVehicleDocuments.clear();
    _currentVehicleMaintenance.clear();
    _allMaintenanceRecords.clear();
    _expiringDocuments.clear();
    _dashboardSummary = const DashboardSummary();
    _searchQuery = '';
    _statusFilter = 'All';
    _companyFilter = 'All';
    _typeFilter = 'All';
    _currentPage = 1;
    await _sessionService.clearSession();
    notifyListeners();
  }

  // --- Vehicle Actions ---
  Future<void> fetchVehicles() async {
    _isLoadingVehicles = true;
    _vehiclesError = null;
    notifyListeners();

    try {
      final list = await _vehicleApiService.getAllVehicles(token: _authToken);
      _vehicles.clear();
      _vehicles.addAll(list);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        logout();
        _vehiclesError = 'Your session has expired. Please sign in again.';
        return;
      }
      _vehiclesError = e.message;
    } catch (_) {
      _vehiclesError = 'Unable to connect to VMS backend server.';
    } finally {
      _isLoadingVehicles = false;
      notifyListeners();
    }
  }

  Vehicle? getVehicleById(String id) {
    try {
      return _vehicles.firstWhere((v) => v.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    try {
      final created = await _vehicleApiService.createVehicle(vehicle, token: _authToken);
      _vehicles.insert(0, created);
      fetchDashboardSummary();
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      if (e.isUnauthorized) logout();
      rethrow;
    }
  }

  Future<Vehicle> updateVehicle(Vehicle updatedVehicle) async {
    try {
      final updated = await _vehicleApiService.updateVehicle(
        updatedVehicle.id,
        updatedVehicle,
        token: _authToken,
      );
      final index = _vehicles.indexWhere((v) => v.id == updated.id);
      if (index != -1) {
        _vehicles[index] = updated;
      } else {
        _vehicles.insert(0, updated);
      }
      fetchDashboardSummary();
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      if (e.isUnauthorized) logout();
      rethrow;
    }
  }

  Future<bool> deleteVehicle(String id) async {
    try {
      await _vehicleApiService.deleteVehicle(id, token: _authToken);
      _vehicles.removeWhere((v) => v.id == id);
      fetchDashboardSummary();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) logout();
      rethrow;
    }
  }

  // --- Driver Actions ---
  Future<void> fetchDrivers() async {
    _isLoadingDrivers = true;
    _driversError = null;
    notifyListeners();

    try {
      final list = await _driverApiService.getAllDrivers(token: _authToken);
      _drivers.clear();
      _drivers.addAll(list);
      fetchAvailableDrivers();
    } on ApiException catch (e) {
      _driversError = e.message;
    } catch (_) {
      _driversError = 'Unable to fetch drivers.';
    } finally {
      _isLoadingDrivers = false;
      notifyListeners();
    }
  }

  Future<void> fetchAvailableDrivers() async {
    try {
      final list = await _driverApiService.getAvailableDrivers(token: _authToken);
      _availableDrivers.clear();
      _availableDrivers.addAll(list);
      notifyListeners();
    } catch (_) {}
  }

  Future<Driver> addDriver(Driver driver) async {
    final created = await _driverApiService.createDriver(driver, token: _authToken);
    _drivers.insert(0, created);
    fetchAvailableDrivers();
    fetchDashboardSummary();
    notifyListeners();
    return created;
  }

  Future<Driver> updateDriver(Driver driver) async {
    final updated = await _driverApiService.updateDriver(driver.id, driver, token: _authToken);
    final idx = _drivers.indexWhere((d) => d.id == updated.id);
    if (idx != -1) _drivers[idx] = updated;
    fetchAvailableDrivers();
    fetchVehicles();
    notifyListeners();
    return updated;
  }

  Future<void> deleteDriver(String id) async {
    await _driverApiService.deleteDriver(id, token: _authToken);
    _drivers.removeWhere((d) => d.id == id);
    fetchAvailableDrivers();
    fetchVehicles();
    fetchDashboardSummary();
    notifyListeners();
  }

  Future<Vehicle> assignDriver(String vehicleId, String driverId) async {
    final updated = await _vehicleApiService.assignDriver(vehicleId, driverId, token: _authToken);
    final idx = _vehicles.indexWhere((v) => v.id == updated.id);
    if (idx != -1) _vehicles[idx] = updated;
    fetchDrivers();
    fetchDashboardSummary();
    notifyListeners();
    return updated;
  }

  Future<Vehicle> unassignDriver(String vehicleId) async {
    final updated = await _vehicleApiService.unassignDriver(vehicleId, token: _authToken);
    final idx = _vehicles.indexWhere((v) => v.id == updated.id);
    if (idx != -1) _vehicles[idx] = updated;
    fetchDrivers();
    fetchDashboardSummary();
    notifyListeners();
    return updated;
  }

  // --- Document Actions ---
  Future<void> fetchDocumentsForVehicle(String vehicleId) async {
    _isLoadingDocuments = true;
    _documentsError = null;
    _activeDocumentVehicleId = vehicleId;
    notifyListeners();

    try {
      final docs = await _documentApiService.getDocumentsByVehicle(vehicleId, token: _authToken);
      _currentVehicleDocuments.clear();
      _currentVehicleDocuments.addAll(docs);
    } catch (e) {
      _documentsError = 'Failed to load documents.';
    } finally {
      _isLoadingDocuments = false;
      notifyListeners();
    }
  }

  Future<VehicleDocument> uploadVehicleDocument({
    required String vehicleId,
    required String documentType,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    String? fileUrl,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final created = await _documentApiService.uploadDocument(
      vehicleId: vehicleId,
      documentType: documentType,
      documentNumber: documentNumber,
      issueDate: issueDate,
      expiryDate: expiryDate,
      notes: notes,
      fileUrl: fileUrl,
      fileBytes: fileBytes,
      fileName: fileName,
      token: _authToken,
    );

    if (_activeDocumentVehicleId == vehicleId) {
      _currentVehicleDocuments.insert(0, created);
    }
    fetchVehicles();
    fetchExpiringDocuments();
    fetchDashboardSummary();
    notifyListeners();
    return created;
  }

  Future<void> deleteVehicleDocument(String vehicleId, String docId) async {
    await _documentApiService.deleteDocument(vehicleId, docId, token: _authToken);
    _currentVehicleDocuments.removeWhere((d) => d.id == docId);
    fetchVehicles();
    fetchExpiringDocuments();
    fetchDashboardSummary();
    notifyListeners();
  }

  Future<void> fetchExpiringDocuments() async {
    try {
      final docs = await _documentApiService.getExpiringDocuments(withinDays: 30, token: _authToken);
      _expiringDocuments.clear();
      _expiringDocuments.addAll(docs);
      notifyListeners();
    } catch (_) {}
  }

  // --- Maintenance Actions ---
  Future<void> fetchMaintenanceForVehicle(String vehicleId) async {
    _isLoadingMaintenance = true;
    _maintenanceError = null;
    _activeMaintenanceVehicleId = vehicleId;
    notifyListeners();

    try {
      final recs = await _maintenanceApiService.getRecordsByVehicle(vehicleId, token: _authToken);
      _currentVehicleMaintenance.clear();
      _currentVehicleMaintenance.addAll(recs);
    } catch (_) {
      _maintenanceError = 'Failed to load maintenance records.';
    } finally {
      _isLoadingMaintenance = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllMaintenance() async {
    try {
      final recs = await _maintenanceApiService.getAllRecords(token: _authToken);
      _allMaintenanceRecords.clear();
      _allMaintenanceRecords.addAll(recs);
      notifyListeners();
    } catch (_) {}
  }

  Future<MaintenanceRecord> addMaintenanceRecord(String vehicleId, MaintenanceRecord record) async {
    final created = await _maintenanceApiService.createRecord(vehicleId, record, token: _authToken);
    if (_activeMaintenanceVehicleId == vehicleId) {
      _currentVehicleMaintenance.insert(0, created);
    }
    _allMaintenanceRecords.insert(0, created);
    fetchVehicles();
    fetchDashboardSummary();
    notifyListeners();
    return created;
  }

  Future<void> deleteMaintenanceRecord(String id) async {
    await _maintenanceApiService.deleteRecord(id, token: _authToken);
    _currentVehicleMaintenance.removeWhere((m) => m.id == id);
    _allMaintenanceRecords.removeWhere((m) => m.id == id);
    fetchVehicles();
    fetchDashboardSummary();
    notifyListeners();
  }

  // --- Dashboard Actions ---
  Future<void> fetchDashboardSummary() async {
    _isLoadingDashboard = true;
    _dashboardError = null;
    notifyListeners();

    try {
      _dashboardSummary = await _dashboardApiService.getDashboardSummary(token: _authToken);
    } catch (_) {
      _dashboardError = 'Failed to refresh dashboard.';
    } finally {
      _isLoadingDashboard = false;
      notifyListeners();
    }
  }

  // --- Search, Filter, Sort, Pagination Controls ---
  void setSearchQuery(String query) {
    _searchQuery = query;
    _currentPage = 1;
    notifyListeners();
  }

  void setDriverSearchQuery(String query) {
    _driverSearchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    _currentPage = 1;
    notifyListeners();
  }

  void setCompanyFilter(String company) {
    _companyFilter = company;
    _currentPage = 1;
    notifyListeners();
  }

  void setTypeFilter(String type) {
    _typeFilter = type;
    _currentPage = 1;
    notifyListeners();
  }

  void setSorting(String sortBy) {
    if (_sortBy == sortBy) {
      _sortAscending = !_sortAscending;
    } else {
      _sortBy = sortBy;
      _sortAscending = true;
    }
    notifyListeners();
  }

  void setPage(int page) {
    if (page >= 1 && page <= totalPages) {
      _currentPage = page;
      notifyListeners();
    }
  }

  void setPageSize(int size) {
    _pageSize = size;
    _currentPage = 1;
    notifyListeners();
  }
}

/// Inherited widget for providing [VmsState] down the widget tree.
class VmsScope extends InheritedNotifier<VmsState> {
  const VmsScope({
    super.key,
    required VmsState state,
    required super.child,
  }) : super(notifier: state);

  static VmsState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VmsScope>();
    assert(scope != null, 'No VmsScope found in context');
    return scope!.notifier!;
  }
}
