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
/// 1. Vehicle Document Upload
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
  String _activeViewName = 'dashboard';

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
  int _totalVehiclesCount = 0;
  int _totalPages = 1;
  VehicleSummary _vehicleSummary = const VehicleSummary();
  final List<Vehicle> _vehicles = [];
  final List<Vehicle> _allVehiclesCache = [];

  // --- Driver State ---
  bool _isLoadingDrivers = false;
  String? _driversError;
  String _driverSearchQuery = '';
  String _driverStatusFilter = 'All';
  String _driverSortBy = 'id';
  bool _driverSortAscending = false;
  int _driverCurrentPage = 1;
  int _driverPageSize = 8;
  int _totalDriversCount = 0;
  int _driverTotalPages = 1;
  DriverSummary _driverSummary = const DriverSummary();
  final List<Driver> _drivers = [];
  final List<Driver> _allDriversCache = [];
  final List<Driver> _availableDrivers = [];

  // --- Document State ---
  bool _isLoadingDocuments = false;
  String? _documentsError;
  String? _activeDocumentVehicleId;
  String _docSearchQuery = '';
  String _docTypeFilter = 'ALL';
  String _docStatusFilter = 'ALL';
  String _docVehicleFilter = 'ALL';
  String _docSortBy = 'id';
  bool _docSortAscending = false;
  int _docCurrentPage = 1;
  int _docPageSize = 8;
  int _totalDocsCount = 0;
  int _docTotalPages = 1;
  DocumentSummary _documentSummary = const DocumentSummary();
  final List<VehicleDocument> _currentVehicleDocuments = [];
  final List<VehicleDocument> _allDocuments = [];
  final List<VehicleDocument> _expiringDocuments = [];

  // --- Maintenance State ---
  bool _isLoadingMaintenance = false;
  String? _maintenanceError;
  String? _activeMaintenanceVehicleId;
  String _maintenanceSearchQuery = '';
  String _maintenanceStatusFilter = 'All';
  String _maintenanceSortBy = 'serviceDate';
  bool _maintenanceSortAscending = false;
  int _maintenanceCurrentPage = 1;
  int _maintenancePageSize = 8;
  int _totalMaintenanceCount = 0;
  int _maintenanceTotalPages = 1;
  MaintenanceSummary _maintenanceSummary = const MaintenanceSummary();
  final List<MaintenanceRecord> _currentVehicleMaintenance = [];
  final List<MaintenanceRecord> _allMaintenanceRecords = [];

  // --- Dashboard State ---
  bool _isLoadingDashboard = false;
  String? _dashboardError;
  DashboardSummary _dashboardSummary = const DashboardSummary();
  int _dashboardMonths = 6;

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
  String get activeViewName => _activeViewName;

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
  List<Vehicle> get allVehicles => _allVehiclesCache.isNotEmpty ? List.unmodifiable(_allVehiclesCache) : List.unmodifiable(_vehicles);
  int get totalVehiclesCount => _totalVehiclesCount > 0 ? _totalVehiclesCount : _vehicles.length;

  // Drivers
  bool get isLoadingDrivers => _isLoadingDrivers;
  String? get driversError => _driversError;
  String get driverSearchQuery => _driverSearchQuery;
  String get driverStatusFilter => _driverStatusFilter;
  String get driverSortBy => _driverSortBy;
  bool get driverSortAscending => _driverSortAscending;
  int get driverCurrentPage => _driverCurrentPage;
  int get driverPageSize => _driverPageSize;
  int get totalDriversCount => _totalDriversCount > 0 ? _totalDriversCount : _drivers.length;
  int get driverTotalPages => _driverTotalPages > 0 ? _driverTotalPages : 1;
  DriverSummary get driverSummary => _driverSummary;
  List<Driver> get drivers => _allDriversCache.isNotEmpty ? List.unmodifiable(_allDriversCache) : List.unmodifiable(_drivers);
  List<Driver> get paginatedDrivers => List.unmodifiable(_drivers);
  List<Driver> get availableDrivers => List.unmodifiable(_availableDrivers);

  List<Driver> get filteredDrivers => List.unmodifiable(_drivers);

  // Documents
  bool get isLoadingDocuments => _isLoadingDocuments;
  String? get documentsError => _documentsError;
  String? get activeDocumentVehicleId => _activeDocumentVehicleId;
  String get docSearchQuery => _docSearchQuery;
  String get docTypeFilter => _docTypeFilter;
  String get docStatusFilter => _docStatusFilter;
  String get docVehicleFilter => _docVehicleFilter;
  String get docSortBy => _docSortBy;
  bool get docSortAscending => _docSortAscending;
  int get docCurrentPage => _docCurrentPage;
  int get docPageSize => _docPageSize;
  int get totalDocsCount => _totalDocsCount > 0 ? _totalDocsCount : _allDocuments.length;
  int get docTotalPages => _docTotalPages > 0 ? _docTotalPages : 1;
  DocumentSummary get documentSummary => _documentSummary;
  List<VehicleDocument> get currentVehicleDocuments => List.unmodifiable(_currentVehicleDocuments);
  List<VehicleDocument> get paginatedDocuments => List.unmodifiable(_allDocuments);
  List<VehicleDocument> get allDocuments => List.unmodifiable(_allDocuments);
  List<VehicleDocument> get expiringDocuments => List.unmodifiable(_expiringDocuments);
  int get totalDocumentsCount => _documentSummary.totalDocuments;
  int get expiredDocumentsCount => _documentSummary.expiredDocuments;
  int get expiringSoonDocumentsCount => _documentSummary.expiringSoonDocuments;
  int get urgentDocumentsCount => _documentSummary.expiredDocuments + _documentSummary.expiringSoonDocuments;

  // Maintenance
  bool get isLoadingMaintenance => _isLoadingMaintenance;
  String? get maintenanceError => _maintenanceError;
  String? get activeMaintenanceVehicleId => _activeMaintenanceVehicleId;
  String get maintenanceSearchQuery => _maintenanceSearchQuery;
  String get maintenanceStatusFilter => _maintenanceStatusFilter;
  String get maintenanceSortBy => _maintenanceSortBy;
  bool get maintenanceSortAscending => _maintenanceSortAscending;
  int get maintenanceCurrentPage => _maintenanceCurrentPage;
  int get maintenancePageSize => _maintenancePageSize;
  int get totalMaintenanceCount => _totalMaintenanceCount > 0 ? _totalMaintenanceCount : _allMaintenanceRecords.length;
  int get maintenanceTotalPages => _maintenanceTotalPages > 0 ? _maintenanceTotalPages : 1;
  MaintenanceSummary get maintenanceSummary => _maintenanceSummary;
  List<MaintenanceRecord> get currentVehicleMaintenance => List.unmodifiable(_currentVehicleMaintenance);
  List<MaintenanceRecord> get allMaintenanceRecords => List.unmodifiable(_allMaintenanceRecords);
  List<MaintenanceRecord> get paginatedMaintenanceRecords => List.unmodifiable(_allMaintenanceRecords);

  // Dashboard
  bool get isLoadingDashboard => _isLoadingDashboard;
  String? get dashboardError => _dashboardError;
  DashboardSummary get dashboardSummary => _dashboardSummary;
  int get dashboardMonths => _dashboardMonths;

  // Server-Filtered & Server-Sorted Vehicles
  List<Vehicle> get filteredVehicles => List.unmodifiable(_vehicles);

  // Server-Paginated Vehicles
  List<Vehicle> get paginatedVehicles => List.unmodifiable(_vehicles);

  int get totalPages => _totalPages > 0 ? _totalPages : 1;

  // Fleet-wide vehicle summary counts sourced from dedicated GET /api/vehicles/summary API
  VehicleSummary get vehicleSummary => _vehicleSummary;
  int get totalCount => _vehicleSummary.totalVehicles;
  int get activeCount => _vehicleSummary.activeVehicles;
  int get maintenanceCount => _vehicleSummary.maintenanceVehicles;
  int get inactiveCount => _vehicleSummary.inactiveVehicles;

  // --- Initial Mass Load ---
  Future<void> loadAllFleetData() async {
    await Future.wait([
      fetchVehicles(),
      fetchVehicleSummary(),
      fetchAllVehiclesRaw(),
      fetchDrivers(),
      fetchDriverSummary(),
      fetchDashboardSummary(),
      fetchExpiringDocuments(),
      fetchAllDocuments(),
      fetchDocumentSummary(),
      fetchAllMaintenance(),
      fetchMaintenanceSummary(),
    ]);
  }

  // --- Session Management ---
  void setActiveViewName(String viewName) {
    if (_activeViewName != viewName) {
      _activeViewName = viewName;
      _sessionService.saveActiveView(viewName);
    }
  }

  Future<void> restoreSession() async {
    try {
      final session = await _sessionService.getSession();
      final savedView = await _sessionService.getActiveView();
      if (savedView != null && savedView.isNotEmpty) {
        _activeViewName = savedView;
      }
      if (session != null && session['token'] != null && session['token']!.isNotEmpty) {
        _authToken = session['token'];
        _currentUser = session['user'] ?? '';
        _isAuthenticated = true;
        loadAllFleetData();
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
    _activeViewName = 'dashboard';
    _vehicles.clear();
    _drivers.clear();
    _availableDrivers.clear();
    _currentVehicleDocuments.clear();
    _allDocuments.clear();
    _currentVehicleMaintenance.clear();
    _allMaintenanceRecords.clear();
    _expiringDocuments.clear();
    _dashboardSummary = const DashboardSummary();
    _vehicleSummary = const VehicleSummary();
    _driverSummary = const DriverSummary();
    _documentSummary = const DocumentSummary();
    _maintenanceSummary = const MaintenanceSummary();
    _searchQuery = '';
    _statusFilter = 'All';
    _companyFilter = 'All';
    _typeFilter = 'All';
    _currentPage = 1;
    _allVehiclesCache.clear();
    _driverSearchQuery = '';
    _driverStatusFilter = 'All';
    _driverCurrentPage = 1;
    _totalDriversCount = 0;
    _driverTotalPages = 1;
    _allDriversCache.clear();
    _docSearchQuery = '';
    _docTypeFilter = 'ALL';
    _docStatusFilter = 'ALL';
    _docVehicleFilter = 'ALL';
    _docCurrentPage = 1;
    _totalDocsCount = 0;
    _docTotalPages = 1;
    _maintenanceSearchQuery = '';
    _maintenanceStatusFilter = 'All';
    _maintenanceCurrentPage = 1;
    _totalMaintenanceCount = 0;
    _maintenanceTotalPages = 1;
    await _sessionService.clearSession();
    notifyListeners();
  }

  // --- Vehicle Actions (Server-side paginated, filtered, searched and sorted) ---
  Future<void> fetchVehicles({bool resetPage = false}) async {
    if (resetPage) _currentPage = 1;
    _isLoadingVehicles = true;
    _vehiclesError = null;
    notifyListeners();

    try {
      final pageResponse = await _vehicleApiService.getVehiclesPaginated(
        search: _searchQuery,
        status: _statusFilter,
        company: _companyFilter,
        type: _typeFilter,
        page: _currentPage - 1,
        size: _pageSize,
        sortBy: _sortBy,
        sortDir: _sortAscending ? 'asc' : 'desc',
        token: _authToken,
      );
      _vehicles.clear();
      _vehicles.addAll(pageResponse.content);
      _totalVehiclesCount = pageResponse.totalElements;
      _totalPages = pageResponse.totalPages > 0 ? pageResponse.totalPages : 1;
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

  Future<void> fetchAllVehiclesRaw() async {
    try {
      final list = await _vehicleApiService.getAllVehicles(token: _authToken);
      _allVehiclesCache.clear();
      _allVehiclesCache.addAll(list);
      notifyListeners();
    } catch (_) {}
  }

  Vehicle? getVehicleById(String id) {
    try {
      return _vehicles.firstWhere((v) => v.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> fetchVehicleSummary() async {
    try {
      _vehicleSummary = await _vehicleApiService.getVehicleSummary(token: _authToken);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> fetchDriverSummary() async {
    try {
      _driverSummary = await _driverApiService.getDriverSummary(token: _authToken);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> fetchDocumentSummary() async {
    try {
      _documentSummary = await _documentApiService.getDocumentSummary(token: _authToken);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> fetchMaintenanceSummary() async {
    try {
      _maintenanceSummary = await _maintenanceApiService.getMaintenanceSummary(token: _authToken);
      notifyListeners();
    } catch (_) {}
  }

  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    try {
      final created = await _vehicleApiService.createVehicle(vehicle, token: _authToken);
      _vehicles.insert(0, created);
      fetchVehicles();
      fetchAllVehiclesRaw();
      fetchVehicleSummary();
      fetchDriverSummary();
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
      fetchVehicleSummary();
      fetchDriverSummary();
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
      fetchVehicles();
      fetchAllVehiclesRaw();
      fetchVehicleSummary();
      fetchDriverSummary();
      fetchDocumentSummary();
      fetchMaintenanceSummary();
      fetchDashboardSummary();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) logout();
      rethrow;
    }
  }

  // --- Driver Actions (Server-side paginated, filtered, searched and sorted) ---
  Future<void> fetchDrivers({bool resetPage = false}) async {
    if (resetPage) _driverCurrentPage = 1;
    _isLoadingDrivers = true;
    _driversError = null;
    notifyListeners();

    try {
      final pageResponse = await _driverApiService.getDriversPaginated(
        search: _driverSearchQuery,
        status: _driverStatusFilter,
        page: _driverCurrentPage - 1,
        size: _driverPageSize,
        sortBy: _driverSortBy,
        sortDir: _driverSortAscending ? 'asc' : 'desc',
        token: _authToken,
      );
      _drivers.clear();
      _drivers.addAll(pageResponse.content);
      _totalDriversCount = pageResponse.totalElements;
      _driverTotalPages = pageResponse.totalPages > 0 ? pageResponse.totalPages : 1;
      fetchAllDriversRaw();
      fetchAvailableDrivers();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        logout();
        _driversError = 'Your session has expired. Please sign in again.';
        return;
      }
      _driversError = e.message;
    } catch (_) {
      _driversError = 'Unable to fetch drivers.';
    } finally {
      _isLoadingDrivers = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllDriversRaw() async {
    try {
      final list = await _driverApiService.getAllDrivers(token: _authToken);
      _allDriversCache.clear();
      _allDriversCache.addAll(list);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> fetchAvailableDrivers({String? search}) async {
    try {
      final list = await _driverApiService.getAvailableDrivers(search: search, token: _authToken);
      if (search == null || search.trim().isEmpty) {
        _availableDrivers.clear();
        _availableDrivers.addAll(list);
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Queries backend `/api/drivers/available?search=...` with offline fallback to local cache.
  Future<List<Driver>> searchAvailableDrivers(String query) async {
    final q = query.trim();
    try {
      final list = await _driverApiService.getAvailableDrivers(search: q, token: _authToken);
      if (q.isEmpty) {
        _availableDrivers
          ..clear()
          ..addAll(list);
        notifyListeners();
      }
      return list;
    } catch (_) {
      final source = _availableDrivers.isNotEmpty
          ? _availableDrivers
          : drivers.where((d) => d.isActive && !d.hasAssignedVehicle).toList();
      if (q.isEmpty) return source;
      final lower = q.toLowerCase();
      return source.where((d) {
        return d.name.toLowerCase().contains(lower) ||
            d.licenseNumber.toLowerCase().contains(lower) ||
            d.phone.toLowerCase().contains(lower) ||
            (d.email?.toLowerCase().contains(lower) ?? false);
      }).toList();
    }
  }

  /// Queries backend `/api/vehicles?search=...` with offline fallback to local cache.
  Future<List<Vehicle>> searchVehiclesForPicker(String query) async {
    final q = query.trim();
    try {
      final list = await _vehicleApiService.getAllVehicles(search: q, token: _authToken);
      if (q.isEmpty && list.isNotEmpty) {
        _allVehiclesCache
          ..clear()
          ..addAll(list);
        notifyListeners();
      }
      return list;
    } catch (_) {
      final source = allVehicles;
      if (q.isEmpty) return source;
      final lower = q.toLowerCase();
      return source.where((v) {
        return v.vehicleNumber.toLowerCase().contains(lower) ||
            v.brand.toLowerCase().contains(lower) ||
            v.model.toLowerCase().contains(lower) ||
            v.company.toLowerCase().contains(lower) ||
            v.type.toLowerCase().contains(lower);
      }).toList();
    }
  }

  Future<Driver> addDriver(Driver driver, {Uint8List? fileBytes, String? fileName}) async {
    final created = await _driverApiService.createDriver(driver, fileBytes: fileBytes, fileName: fileName, token: _authToken);
    _drivers.insert(0, created);
    fetchDrivers();
    fetchAvailableDrivers();
    fetchDriverSummary();
    fetchVehicles();
    fetchDashboardSummary();
    notifyListeners();
    return created;
  }

  Future<Driver> updateDriver(Driver driver, {Uint8List? fileBytes, String? fileName}) async {
    final updated = await _driverApiService.updateDriver(driver.id, driver, fileBytes: fileBytes, fileName: fileName, token: _authToken);
    final idx = _drivers.indexWhere((d) => d.id == updated.id);
    if (idx != -1) _drivers[idx] = updated;
    fetchDrivers();
    fetchAvailableDrivers();
    fetchDriverSummary();
    fetchVehicles();
    fetchDashboardSummary();
    notifyListeners();
    return updated;
  }

  Future<void> deleteDriver(String id) async {
    await _driverApiService.deleteDriver(id, token: _authToken);
    _drivers.removeWhere((d) => d.id == id);
    fetchDrivers();
    fetchAvailableDrivers();
    fetchDriverSummary();
    fetchVehicles();
    fetchDashboardSummary();
    notifyListeners();
  }

  Future<Driver> removeDriverLicenseFile(String driverId) async {
    final updated = await _driverApiService.removeDriverFile(driverId, token: _authToken);
    final idx = _drivers.indexWhere((d) => d.id == updated.id);
    if (idx != -1) _drivers[idx] = updated;
    final cacheIdx = _allDriversCache.indexWhere((d) => d.id == updated.id);
    if (cacheIdx != -1) _allDriversCache[cacheIdx] = updated;
    notifyListeners();
    return updated;
  }

  Future<Vehicle> assignDriver(String vehicleId, String driverId) async {
    final updated = await _vehicleApiService.assignDriver(vehicleId, driverId, token: _authToken);
    final idx = _vehicles.indexWhere((v) => v.id == updated.id);
    if (idx != -1) _vehicles[idx] = updated;
    fetchDrivers();
    fetchAvailableDrivers();
    fetchDriverSummary();
    fetchDashboardSummary();
    notifyListeners();
    return updated;
  }

  Future<Vehicle> unassignDriver(String vehicleId) async {
    final updated = await _vehicleApiService.unassignDriver(vehicleId, token: _authToken);
    final idx = _vehicles.indexWhere((v) => v.id == updated.id);
    if (idx != -1) _vehicles[idx] = updated;
    fetchDrivers();
    fetchAvailableDrivers();
    fetchDriverSummary();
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
    DateTime? renewDate,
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
      renewDate: renewDate,
      notes: notes,
      fileUrl: fileUrl,
      fileBytes: fileBytes,
      fileName: fileName,
      token: _authToken,
    );

    if (_activeDocumentVehicleId == vehicleId) {
      _currentVehicleDocuments.insert(0, created);
    }
    _allDocuments.insert(0, created);
    fetchVehicles();
    fetchExpiringDocuments();
    fetchAllDocuments();
    fetchDocumentSummary();
    fetchDashboardSummary();
    notifyListeners();
    return created;
  }

  Future<VehicleDocument> updateVehicleDocument({
    required String vehicleId,
    required String docId,
    required String documentType,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    DateTime? renewDate,
    String? notes,
    String? fileUrl,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final updated = await _documentApiService.updateDocument(
      vehicleId: vehicleId,
      docId: docId,
      documentType: documentType,
      documentNumber: documentNumber,
      issueDate: issueDate,
      expiryDate: expiryDate,
      renewDate: renewDate,
      notes: notes,
      fileUrl: fileUrl,
      fileBytes: fileBytes,
      fileName: fileName,
      token: _authToken,
    );

    final currIdx = _currentVehicleDocuments.indexWhere((d) => d.id == updated.id);
    if (currIdx != -1) _currentVehicleDocuments[currIdx] = updated;
    final allIdx = _allDocuments.indexWhere((d) => d.id == updated.id);
    if (allIdx != -1) _allDocuments[allIdx] = updated;

    fetchVehicles();
    fetchExpiringDocuments();
    fetchAllDocuments();
    fetchDocumentSummary();
    fetchDashboardSummary();
    notifyListeners();
    return updated;
  }

  Future<void> deleteVehicleDocument(String vehicleId, String docId) async {
    await _documentApiService.deleteDocument(vehicleId, docId, token: _authToken);
    _currentVehicleDocuments.removeWhere((d) => d.id == docId);
    _allDocuments.removeWhere((d) => d.id == docId);
    fetchVehicles();
    fetchExpiringDocuments();
    fetchAllDocuments();
    fetchDocumentSummary();
    fetchDashboardSummary();
    notifyListeners();
  }

  Future<VehicleDocument> removeVehicleDocumentFile(String vehicleId, String docId) async {
    final updated = await _documentApiService.removeDocumentFile(vehicleId, docId, token: _authToken);
    final currIdx = _currentVehicleDocuments.indexWhere((d) => d.id == updated.id);
    if (currIdx != -1) _currentVehicleDocuments[currIdx] = updated;
    final allIdx = _allDocuments.indexWhere((d) => d.id == updated.id);
    if (allIdx != -1) _allDocuments[allIdx] = updated;
    fetchAllDocuments();
    notifyListeners();
    return updated;
  }

  Future<void> fetchAllDocuments({bool resetPage = false}) async {
    if (resetPage) _docCurrentPage = 1;
    _isLoadingDocuments = true;
    _documentsError = null;
    notifyListeners();

    try {
      final pageResponse = await _documentApiService.getDocumentsPaginated(
        search: _docSearchQuery,
        documentType: _docTypeFilter,
        expiryStatus: _docStatusFilter,
        vehicleId: _docVehicleFilter,
        page: _docCurrentPage - 1,
        size: _docPageSize,
        sortBy: _docSortBy,
        sortDir: _docSortAscending ? 'asc' : 'desc',
        token: _authToken,
      );
      _allDocuments.clear();
      _allDocuments.addAll(pageResponse.content);
      _totalDocsCount = pageResponse.totalElements;
      _docTotalPages = pageResponse.totalPages > 0 ? pageResponse.totalPages : 1;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        logout();
        _documentsError = 'Your session has expired. Please sign in again.';
        return;
      }
      _documentsError = e.message;
    } catch (_) {
      _documentsError = 'Failed to load fleet documents.';
    } finally {
      _isLoadingDocuments = false;
      notifyListeners();
    }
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

  Future<void> fetchAllMaintenance({bool resetPage = false}) async {
    if (resetPage) _maintenanceCurrentPage = 1;
    _isLoadingMaintenance = true;
    _maintenanceError = null;
    notifyListeners();

    try {
      final pageResponse = await _maintenanceApiService.getRecordsPaginated(
        search: _maintenanceSearchQuery,
        status: _maintenanceStatusFilter,
        page: _maintenanceCurrentPage - 1,
        size: _maintenancePageSize,
        sortBy: _maintenanceSortBy,
        sortDir: _maintenanceSortAscending ? 'asc' : 'desc',
        token: _authToken,
      );
      _allMaintenanceRecords.clear();
      _allMaintenanceRecords.addAll(pageResponse.content);
      _totalMaintenanceCount = pageResponse.totalElements;
      _maintenanceTotalPages = pageResponse.totalPages > 0 ? pageResponse.totalPages : 1;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        logout();
        _maintenanceError = 'Your session has expired. Please sign in again.';
        return;
      }
      _maintenanceError = e.message;
    } catch (_) {
      _maintenanceError = 'Unable to fetch maintenance records.';
    } finally {
      _isLoadingMaintenance = false;
      notifyListeners();
    }
  }

  Future<MaintenanceRecord> addMaintenanceRecord(String vehicleId, MaintenanceRecord record) async {
    final created = await _maintenanceApiService.createRecord(vehicleId, record, token: _authToken);
    if (_activeMaintenanceVehicleId == vehicleId) {
      _currentVehicleMaintenance.insert(0, created);
    }
    _allMaintenanceRecords.insert(0, created);
    fetchAllMaintenance();
    fetchVehicles();
    fetchVehicleSummary();
    fetchMaintenanceSummary();
    fetchDashboardSummary();
    notifyListeners();
    return created;
  }

  Future<MaintenanceRecord> updateMaintenanceRecord(String id, MaintenanceRecord record) async {
    final updated = await _maintenanceApiService.updateRecord(id, record, token: _authToken);
    final currIdx = _currentVehicleMaintenance.indexWhere((m) => m.id == updated.id);
    if (currIdx != -1) _currentVehicleMaintenance[currIdx] = updated;
    final allIdx = _allMaintenanceRecords.indexWhere((m) => m.id == updated.id);
    if (allIdx != -1) _allMaintenanceRecords[allIdx] = updated;
    fetchVehicles();
    fetchVehicleSummary();
    fetchMaintenanceSummary();
    fetchDashboardSummary();
    notifyListeners();
    return updated;
  }

  Future<void> deleteMaintenanceRecord(String id) async {
    await _maintenanceApiService.deleteRecord(id, token: _authToken);
    _currentVehicleMaintenance.removeWhere((m) => m.id == id);
    _allMaintenanceRecords.removeWhere((m) => m.id == id);
    fetchAllMaintenance();
    fetchVehicles();
    fetchVehicleSummary();
    fetchMaintenanceSummary();
    fetchDashboardSummary();
    notifyListeners();
  }

  // --- Dashboard Actions ---
  Future<void> setDashboardMonths(int months) async {
    if (months != _dashboardMonths) {
      _dashboardMonths = months;
      await fetchDashboardSummary(months: months);
    }
  }

  Future<void> fetchDashboardSummary({int? months}) async {
    final targetMonths = months ?? _dashboardMonths;
    _dashboardMonths = targetMonths;
    _isLoadingDashboard = true;
    _dashboardError = null;
    notifyListeners();

    try {
      _dashboardSummary = await _dashboardApiService.getDashboardSummary(
        months: targetMonths,
        token: _authToken,
      );
    } catch (_) {
      _dashboardError = 'Failed to refresh dashboard.';
    } finally {
      _isLoadingDashboard = false;
      notifyListeners();
    }
  }

  // --- Search, Filter, Sort, Pagination Controls (Delegated to Server) ---
  void setSearchQuery(String query) {
    _searchQuery = query;
    _currentPage = 1;
    fetchVehicles();
  }

  void setDriverSearchQuery(String query) {
    _driverSearchQuery = query;
    _driverCurrentPage = 1;
    fetchDrivers();
  }

  void setDriverStatusFilter(String status) {
    _driverStatusFilter = status;
    _driverCurrentPage = 1;
    fetchDrivers();
  }

  void setDriverSorting(String sortBy) {
    if (_driverSortBy == sortBy) {
      _driverSortAscending = !_driverSortAscending;
    } else {
      _driverSortBy = sortBy;
      _driverSortAscending = true;
    }
    _driverCurrentPage = 1;
    fetchDrivers();
  }

  void setDriverPage(int page) {
    if (page >= 1 && page <= _driverTotalPages && page != _driverCurrentPage) {
      _driverCurrentPage = page;
      fetchDrivers();
    }
  }

  void setDriverPageSize(int size) {
    if (_driverPageSize != size) {
      _driverPageSize = size;
      _driverCurrentPage = 1;
      fetchDrivers();
    }
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    _currentPage = 1;
    fetchVehicles();
  }

  void setCompanyFilter(String company) {
    _companyFilter = company;
    _currentPage = 1;
    fetchVehicles();
  }

  void setTypeFilter(String type) {
    _typeFilter = type;
    _currentPage = 1;
    fetchVehicles();
  }

  void setSorting(String sortBy) {
    if (_sortBy == sortBy) {
      _sortAscending = !_sortAscending;
    } else {
      _sortBy = sortBy;
      _sortAscending = true;
    }
    _currentPage = 1;
    fetchVehicles();
  }

  void setPage(int page) {
    if (page >= 1 && page <= _totalPages && page != _currentPage) {
      _currentPage = page;
      fetchVehicles();
    }
  }

  void setPageSize(int size) {
    if (_pageSize != size) {
      _pageSize = size;
      _currentPage = 1;
      fetchVehicles();
    }
  }

  void setMaintenanceSearchQuery(String query) {
    _maintenanceSearchQuery = query;
    _maintenanceCurrentPage = 1;
    fetchAllMaintenance();
  }

  void setMaintenanceStatusFilter(String status) {
    _maintenanceStatusFilter = status;
    _maintenanceCurrentPage = 1;
    fetchAllMaintenance();
  }

  void setMaintenanceSorting(String sortBy) {
    if (_maintenanceSortBy == sortBy) {
      _maintenanceSortAscending = !_maintenanceSortAscending;
    } else {
      _maintenanceSortBy = sortBy;
      _maintenanceSortAscending = true;
    }
    _maintenanceCurrentPage = 1;
    fetchAllMaintenance();
  }

  void setMaintenancePage(int page) {
    if (page >= 1 && page <= _maintenanceTotalPages && page != _maintenanceCurrentPage) {
      _maintenanceCurrentPage = page;
      fetchAllMaintenance();
    }
  }

  void setMaintenancePageSize(int size) {
    if (_maintenancePageSize != size) {
      _maintenancePageSize = size;
      _maintenanceCurrentPage = 1;
      fetchAllMaintenance();
    }
  }

  // --- Document Search, Filter, Sort, Pagination Controls (Delegated to Server) ---
  void setDocumentSearchQuery(String query) {
    _docSearchQuery = query;
    _docCurrentPage = 1;
    fetchAllDocuments();
  }

  void setDocumentTypeFilter(String type) {
    _docTypeFilter = type;
    _docCurrentPage = 1;
    fetchAllDocuments();
  }

  void setDocumentStatusFilter(String status) {
    _docStatusFilter = status;
    _docCurrentPage = 1;
    fetchAllDocuments();
  }

  void setDocumentVehicleFilter(String vehicleId) {
    _docVehicleFilter = vehicleId;
    _docCurrentPage = 1;
    fetchAllDocuments();
  }

  void resetDocumentFilters() {
    _docSearchQuery = '';
    _docTypeFilter = 'ALL';
    _docStatusFilter = 'ALL';
    _docVehicleFilter = 'ALL';
    _docCurrentPage = 1;
    fetchAllDocuments();
  }

  void setDocumentSorting(String sortBy) {
    if (_docSortBy == sortBy) {
      _docSortAscending = !_docSortAscending;
    } else {
      _docSortBy = sortBy;
      _docSortAscending = true;
    }
    _docCurrentPage = 1;
    fetchAllDocuments();
  }

  void setDocumentPage(int page) {
    if (page >= 1 && page <= _docTotalPages && page != _docCurrentPage) {
      _docCurrentPage = page;
      fetchAllDocuments();
    }
  }

  void setDocumentPageSize(int size) {
    if (_docPageSize != size) {
      _docPageSize = size;
      _docCurrentPage = 1;
      fetchAllDocuments();
    }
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
