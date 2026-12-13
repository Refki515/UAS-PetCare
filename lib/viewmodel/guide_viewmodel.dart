import 'package:flutter/foundation.dart';

import '../data/guide_repository.dart';
import '../data/guide_changes_repository.dart';
import '../model/care_guide.dart';

class GuideViewModel extends ChangeNotifier {
  GuideViewModel({
    GuideRepository repository = const GuideRepository(),
    GuideChangesRepository? changesRepository,
  }) : _repository = repository,
       _changesRepository = changesRepository,
       _bookmarkedGuideIds = changesRepository == null ? {'kucing-bulu'} : {};

  final GuideChangesRepository? _changesRepository;
  bool _saving = false;
  bool get isSaving => _saving;
  bool _favoritesLoaded = false;

  final GuideRepository _repository;
  GuideCatalog? _catalog;
  bool _isLoading = true;
  bool _requestInProgress = false;
  bool _disposed = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  final Map<String, CareGuide?> _changes = {};

  List<CareGuide> get _guides => [
    ..._changes.values.whereType<CareGuide>(),
    ...(_catalog?.guides ?? const []).where((g) => !_changes.containsKey(g.id)),
  ];

  CareGuide? guideById(String id) {
    for (final guide in _guides) {
      if (guide.id == id) return guide;
    }
    return null;
  }

  List<String> get allPets => _catalog?.petTypes ?? const [];

  Future<void> loadGuides() async {
    if (_requestInProgress || _disposed) return;
    _requestInProgress = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final catalog = await _repository.load();
      if (_disposed) return;
      _catalog = catalog;
      final changes = _changesRepository;
      if (changes != null) {
        final edits = await changes.loadChanges();
        final favorites = await changes.loadFavorites();
        if (_disposed) return;
        _changes
          ..clear()
          ..addAll(edits);
        // Earlier catalogs can contain a different featured ID.
        if (_changes.containsKey(catalog.featuredGuideId) &&
            _changes[catalog.featuredGuideId] == null) {
          _changes.remove(catalog.featuredGuideId);
        }
        _bookmarkedGuideIds
          ..clear()
          ..addAll(favorites);
        _favoritesLoaded = true;
      }
    } catch (_) {
      if (_disposed) return;
      _errorMessage = 'Panduan belum bisa dimuat. Silakan coba lagi.';
    } finally {
      _requestInProgress = false;
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  int _activeTab = 0;
  String _petGroup = 'Semua';
  String _petType = 'Semua';
  String _category = 'Semua';
  String _query = '';
  bool _openedFromHome = false;
  bool _showFavoritesOnly = false;
  final Set<String> _bookmarkedGuideIds;

  int get activeTab => _activeTab;
  String get petGroup => _petGroup;
  String get petType => _petType;
  String get category => _category;
  String get query => _query;
  bool get openedFromHome => _openedFromHome;
  bool get showFavoritesOnly => _showFavoritesOnly;
  Set<String> get bookmarkedGuideIds => Set.unmodifiable(_bookmarkedGuideIds);
  int get bookmarkCount => bookmarkedGuides.length;

  bool isBookmarked(String guideId) => _bookmarkedGuideIds.contains(guideId);

  bool get canToggleBookmark =>
      !_saving &&
      !_isLoading &&
      (_changesRepository == null || _favoritesLoaded);

  Future<bool> toggleBookmark(String guideId) => _write(() async {
    if (_changesRepository != null && !_favoritesLoaded) return false;
    final saved = !_bookmarkedGuideIds.contains(guideId);
    await _changesRepository?.setFavorite(guideId, saved);
    if (_disposed) return false;
    if (saved) {
      _bookmarkedGuideIds.add(guideId);
    } else {
      _bookmarkedGuideIds.remove(guideId);
    }
    return true;
  });

  void setShowFavoritesOnly(bool value) {
    if (_showFavoritesOnly == value) return;
    _showFavoritesOnly = value;
    notifyListeners();
  }

  List<CareGuide> get bookmarkedGuides => _guides
      .where((g) => _bookmarkedGuideIds.contains(g.id))
      .toList(growable: false);

  Map<String, List<String>> get availablePetGroups =>
      _catalog?.petGroups ??
      const {
        'Mamalia': ['Kucing', 'Anjing', 'Kelinci', 'Hamster', 'Marmut'],
        'Unggas & Burung': ['Burung Kicau', 'Ayam Hias', 'Bebek'],
        'Akuatik & Ikan': [
          'Ikan Cupang',
          'Ikan Mas Koki',
          'Ikan Guppy',
          'Kura-kura Air',
        ],
        'Reptil & Eksotis': ['Gecko', 'Sugar Glider', 'Landak Mini'],
      };

  List<String> get availablePets {
    if (_petGroup == 'Semua') {
      return _catalog?.petTypes ?? const [];
    }
    return availablePetGroups[_petGroup] ?? const [];
  }

  List<String> get availableCategories => _catalog?.categories ?? const [];

  String? imageForPet(String pet) {
    for (final guide in _guides) {
      if (guide.petType == pet) return guide.imagePath;
    }
    return null;
  }

  CareGuide get featuredGuide =>
      _guides.firstWhere((guide) => guide.id == _catalog!.featuredGuideId);

  List<CareGuide> get popularGuides => _guides
      .where((guide) => _catalog!.popularGuideIds.contains(guide.id))
      .toList(growable: false);

  List<CareGuide> get filteredGuides {
    final keyword = _query.trim().toLowerCase();
    return _guides
        .where((guide) {
          if (_showFavoritesOnly && !_bookmarkedGuideIds.contains(guide.id)) {
            return false;
          }
          final matchesGroup =
              _petGroup == 'Semua' || guide.petGroup == _petGroup;
          final matchesPet = _petType == 'Semua' || guide.petType == _petType;
          final matchesCategory =
              _category == 'Semua' || guide.category == _category;
          final matchesQuery =
              keyword.isEmpty ||
              '${guide.title} ${guide.petType} ${guide.petGroup}'
                  .toLowerCase()
                  .contains(keyword);
          return matchesGroup && matchesPet && matchesCategory && matchesQuery;
        })
        .toList(growable: false);
  }

  void browse({
    String pet = 'Semua',
    String group = 'Semua',
    String query = '',
    bool favoritesOnly = false,
  }) {
    _activeTab = 1;
    _petGroup = group;
    _petType = pet;
    _category = 'Semua';
    _query = query;
    _showFavoritesOnly = favoritesOnly;
    _openedFromHome = true;
    notifyListeners();
  }

  void selectTab(int index) {
    assert(index >= 0 && index <= 4);
    _activeTab = index;
    _openedFromHome = false;
    notifyListeners();
  }

  Future<bool> saveGuide(CareGuide guide) => _write(() async {
    await _changesRepository?.save(guide);
    if (_disposed) return false;
    _changes[guide.id] = guide;
    return true;
  });

  bool canDeleteGuide(String id) =>
      _guides.length > 1 &&
      id != _catalog?.featuredGuideId &&
      id != 'anjing-jalan' &&
      guideById(id) != null;

  Future<bool> deleteGuide(String id) => _write(() async {
    if (!canDeleteGuide(id)) return false;
    await _changesRepository?.delete(id);
    if (_disposed) return false;
    _changes[id] = null;
    return true;
  });

  Future<bool> _write(Future<bool> Function() operation) async {
    if (_disposed || _saving || _isLoading) return false;
    _saving = true;
    notifyListeners();
    try {
      return await operation();
    } catch (_) {
      return false;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void showHome() {
    _activeTab = 0;
    notifyListeners();
  }

  void setPetGroup(String value) {
    if (_petGroup == value) return;
    _petGroup = value;
    if (_petGroup != 'Semua' &&
        _petType != 'Semua' &&
        !(availablePetGroups[_petGroup]?.contains(_petType) ?? false)) {
      _petType = 'Semua';
    }
    notifyListeners();
  }

  void setPetType(String value) {
    if (_petType == value) return;
    _petType = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (_category == value) return;
    _category = value;
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void resetFilters() {
    _petGroup = 'Semua';
    _petType = 'Semua';
    _category = 'Semua';
    _query = '';
    _showFavoritesOnly = false;
    notifyListeners();
  }
}
