// rental_home.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:rentit/screen/LocationApi.dart';
import 'package:rentit/screen/location_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:rentit/Locations/LocationScreen.dart';
import 'package:rentit/screen/nav/pg_owner_navigation_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rentit/main/PropertyDetails.dart';
import 'package:rentit/main/ViewAllpropertys.dart';
import 'package:rentit/screen/DashboardScreen.dart';

// ─── Constants ────────────────────────────────────────────────────────────────
const String _kBaseUrl          = "http://10.119.213.103:5000";
const String _kSearchHistoryKey = "search_history";
const int    _kMaxHistory       = 8;

const Color kPrimary      = Color(0xFF1EB6A8);
const Color kPrimaryDark  = Color(0xFF0D9488);
const Color kPrimaryLight = Color(0xFFE6FAF8);
const Color kText         = Color(0xFF1A1A2E);
const Color kText2        = Color(0xFF4B5563);
const Color kText3        = Color(0xFF9CA3AF);
const Color kBorder       = Color(0xFFE5E7EB);
const Color kBg           = Color(0xFFF5F6F8);
const Color kRed          = Color(0xFFEF4444);
const Color kBlue         = Color(0xFF3B82F6);
const Color kPurple       = Color(0xFF7C3AED);
const Color kOrange       = Color(0xFFF97316);

// ─── Helpers ──────────────────────────────────────────────────────────────────
String _inr(int n) {
  if (n <= 0) return "0";
  final s = "$n";
  if (s.length <= 3) return s;
  final last3 = s.substring(s.length - 3);
  String rest = s.substring(0, s.length - 3), result = '';
  int count = 0;
  for (int i = rest.length - 1; i >= 0; i--) {
    result = rest[i] + result;
    count++;
    if (count == 2 && i != 0) {
      result = ',$result';
      count = 0;
    }
  }
  return '$result,$last3';
}

double? _minRent(Map p) {
  final roomType = p["roomType"];
  if (roomType is List && roomType.isNotEmpty) {
    final rents = roomType
        .map((r) => double.tryParse(r["rent"]?.toString() ?? "") ?? 0.0)
        .where((r) => r > 0)
        .toList()
      ..sort();
    if (rents.isNotEmpty) return rents.first;
  }
  if (roomType is String) {
    try {
      final parsed = jsonDecode(roomType);
      if (parsed is List && parsed.isNotEmpty) {
        final rents = parsed
            .map((r) => double.tryParse(r["rent"]?.toString() ?? "") ?? 0.0)
            .where((r) => r > 0)
            .toList()
          ..sort();
        if (rents.isNotEmpty) return rents.first;
      }
    } catch (_) {}
  }
  final direct = p["rent"] ?? p["expectedRent"];
  if (direct != null) return double.tryParse(direct.toString());
  return null;
}

String _priceLabel(Map p) {
  final r = _minRent(p);
  if (r == null || r <= 0) return "₹0";
  return "₹${_inr(r.toInt())}";
}

String _address(Map p) {
  final parts = [p["locality"], p["street"], p["city"]]
      .where((e) => e != null && "$e".trim().isNotEmpty)
      .map((e) => "$e".trim())
      .toList();
  return parts.isNotEmpty ? parts.join(", ") : (p["city"] ?? "");
}

String _addressFull(Map p) {
  final parts = [p["locality"], p["landmark"], p["city"]]
      .where((e) => e != null && "$e".trim().isNotEmpty)
      .map((e) => "$e".trim())
      .toList();
  return parts.isNotEmpty ? parts.join(", ") : (p["street"] ?? "");
}

String _imageUrl(dynamic raw) {
  if (raw == null) return "";
  final s = raw.toString();
  if (s.startsWith("http")) return s;
  return "$_kBaseUrl/$s";
}

List<dynamic> _parseJson(dynamic val) {
  if (val == null) return [];
  if (val is List) return val;
  if (val is Map) return val.values.toList();
  try {
    final p = jsonDecode(val.toString());
    return p is List ? p : [];
  } catch (_) {
    return [];
  }
}

String? _jsonText(dynamic val) {
  if (val == null) return null;
  if (val is String) return val;
  final arr = _parseJson(val);
  return arr.isNotEmpty ? arr.join(", ") : null;
}

bool _hasAmenity(Map p, String kw) {
  final joined = [
    ..._parseJson(p["societyAmenities"]),
    ..._parseJson(p["amenities"]),
  ].join(" ").toLowerCase();
  return joined.contains(kw.toLowerCase());
}

String _timeAgo(String? d) {
  if (d == null) return "";
  try {
    final diff = DateTime.now().difference(DateTime.parse(d));
    final days = diff.inDays;
    if (days == 0) return "Today";
    if (days == 1) return "1 day ago";
    if (days < 7) return "$days days ago";
    if (days < 30) {
      final w = (days / 7).floor();
      return "$w week${w > 1 ? 's' : ''} ago";
    }
    final m = (days / 30).floor();
    return "$m month${m > 1 ? 's' : ''} ago";
  } catch (_) {
    return "";
  }
}

// ─── PGModel ──────────────────────────────────────────────────────────────────
class PGModel {
  final int id;
  final double rent;
  final bool foodIncluded;
  final String location;
  final List<dynamic> images;
  final String? sharingType;
  final String? name;
  final String? gender;

  PGModel({
    required this.id,
    required this.rent,
    required this.foodIncluded,
    required this.location,
    required this.images,
    this.sharingType,
    this.name,
    this.gender,
  });

  factory PGModel.fromJson(Map<String, dynamic> j) => PGModel(
        id: j["id"] ?? 0,
        rent: (j["rent"] ?? 0).toDouble(),
        foodIncluded: j["foodIncluded"] ?? false,
        location: j["locality"] ?? j["city"] ?? "",
        images: j["images"] ?? [],
        sharingType: j["sharingType"] is Map
            ? j["sharingType"]["type"] ?? "Single"
            : j["sharingType"]?.toString() ?? "Single",
        name: j["propertyName"]?.toString(),
        gender: j["gender"]?.toString() ?? j["preferredTenant"]?.toString(),
      );
}

// ══════════════════════════════════════════════════════════════════════════════
//  RentHomeScreen
// ══════════════════════════════════════════════════════════════════════════════
class RentHomeScreen extends StatefulWidget {
  const RentHomeScreen({super.key});

  @override
  State<RentHomeScreen> createState() => _RentHomeScreenState();
}

class _RentHomeScreenState extends State<RentHomeScreen> {
  int _navIndex = 0;

  // data
  List<dynamic> _allProps = [];
  bool _loading           = true;
  String? _error;

  // search
  final _searchCtrl  = TextEditingController();
  final _searchFocus = FocusNode();
  bool _showHistory  = false;
  List<String> _history = [];

  // ── FIX: Single flag to track if city has been fetched ──────────────────────
  bool _cityLoaded = false;

  // ── FIX: Normalised current city (lowercase, trimmed) for comparison ────────
  String? _currentCityNormalised;

  // All available cities to show in "Explore More Areas"
  static const List<String> _allExploreCities = [
    "Chennai",
    "Bangalore",
    "Coimbatore",
    "Hyderabad",
  ];

  // ── profile popup
  bool _showProfilePopup = false;
  bool _savingProfile    = false;
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();

  // saved map for food cards
  final Map<String, bool> _saved = {};

  // ── lifecycle ───────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _fetchAll();
    // ── FIX: Call _initLocation() only ONCE — it internally calls _getUserCity()
    _initLocation();
    
    _loadHistory();
    _checkProfile();
    _searchFocus.addListener(() {
      if (_searchFocus.hasFocus && _history.isNotEmpty) {
        setState(() => _showHistory = true);
      } else if (!_searchFocus.hasFocus) {
        Future.delayed(
          const Duration(milliseconds: 180),
          () {
            if (mounted) setState(() => _showHistory = false);
          },
        );
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _s(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  // ── data ────────────────────────────────────────────────────────────────────
  Future<String?> _token() async =>
      (await SharedPreferences.getInstance()).getString("token");

  // ── FIX: _initLocation sends GPS then fetches the city from /user/me ────────
  Future<void> _initLocation() async {
    try {
      final location = await LocationService.getLocation();
      await LocationApi.sendLocation(location);
      print("✅ LOCATION SENT");
    } catch (e) {
      print("Location send error: $e");
    }

    // Always try to fetch city regardless of whether GPS send succeeded
    if (!mounted) return;
    await _getUserCity();
  }

  Future<void> _fetchAll() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error   = null;
    });
    try {
      final token = await _token();
      final res = await http.get(
        Uri.parse("$_kBaseUrl/property/getallpropertys"),
        headers: {if (token != null) "Authorization": "Bearer $token"},
      );
      if (!mounted) return;
      final ct = res.headers["content-type"] ?? "";
      if (!ct.contains("application/json")) {
        throw Exception("Server error (${res.statusCode})");
      }
      if (res.statusCode != 200) {
        throw Exception(jsonDecode(res.body)["message"] ?? "Error");
      }
      final all = jsonDecode(res.body) as List<dynamic>;
      if (!mounted) return;
      setState(() => _allProps = all);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<dynamic> get _pgOnly => _allProps.where((p) {
        final t = (p as Map)["propertyType"]?.toString().toLowerCase() ?? "";
        return t == "pg" || t.contains("pg");
      }).toList();

  List<dynamic> _pgForGender(String g) => _pgOnly.where((p) {
        final raw = (p as Map)["gender"]?.toString().toLowerCase() ??
            (p)["preferredTenant"]?.toString().toLowerCase() ??
            "";
        if (g == "boys") {
          return (raw.contains("boy") || raw.contains("male")) &&
              !raw.contains("female");
        }
        if (g == "girls") return raw.contains("girl") || raw.contains("female");
        return true;
      }).toList();

  bool _hasFoodType(Map p) {
    final food = p["foodType"];
    if (food == null) return false;
    try {
      Map<String, dynamic> f;
      if (food is Map) {
        f = Map<String, dynamic>.from(food);
      } else {
        final decoded = jsonDecode(food.toString());
        if (decoded is! Map) return false;
        f = Map<String, dynamic>.from(decoded);
      }
      return f["breakfast"] == true ||
          f["lunch"] == true ||
          f["dinner"] == true;
    } catch (_) {
      return false;
    }
  }

  List<dynamic> get _withFood =>
      _pgOnly.where((p) => _hasFoodType(p as Map)).toList();

  String _foodLabel(Map p) {
    final food = p["foodType"];
    if (food == null) return "With Food";
    try {
      Map<String, dynamic> f;
      if (food is Map) {
        f = Map<String, dynamic>.from(food);
      } else {
        final decoded = jsonDecode(food.toString());
        if (decoded is! Map) return "With Food";
        f = Map<String, dynamic>.from(decoded);
      }
      final parts = <String>[];
      if (f["breakfast"] == true) parts.add("Breakfast");
      if (f["lunch"] == true) parts.add("Lunch");
      if (f["dinner"] == true) parts.add("Dinner");
      if (parts.isEmpty) return "With Food";
      if (parts.length == 3) return "All Meals";
      return parts.join(" + ");
    } catch (_) {
      return "With Food";
    }
  }

  // ── search history ──────────────────────────────────────────────────────────
  Future<void> _loadHistory() async {
    final p = await SharedPreferences.getInstance();
    _s(() => _history = p.getStringList(_kSearchHistoryKey) ?? []);
  }

  Future<void> _saveQuery(String q) async {
    if (q.trim().isEmpty) return;
    final p = await SharedPreferences.getInstance();
    List<String> h = p.getStringList(_kSearchHistoryKey) ?? [];
    h.remove(q.trim());
    h.insert(0, q.trim());
    if (h.length > _kMaxHistory) h = h.sublist(0, _kMaxHistory);
    await p.setStringList(_kSearchHistoryKey, h);
    _s(() => _history = h);
  }

  Future<void> _clearHistory() async {
    await (await SharedPreferences.getInstance()).remove(_kSearchHistoryKey);
    _s(() => _history = []);
  }

  Future<void> _removeHistoryItem(String item) async {
    final p = await SharedPreferences.getInstance();
    List<String> h = p.getStringList(_kSearchHistoryKey) ?? [];
    h.remove(item);
    await p.setStringList(_kSearchHistoryKey, h);
    _s(() => _history = h);
  }

  void _performSearch(String val) {
    if (val.trim().isEmpty) return;
    _saveQuery(val.trim());
    _searchFocus.unfocus();
    _searchCtrl.clear();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AllPropertiesScreen(queryParams: {"search": val.trim()}),
      ),
    );
  }

  // ── profile ─────────────────────────────────────────────────────────────────
  Future<void> _checkProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      if (token == null || (prefs.getBool("profilePopupShown") ?? false)) return;
      final res = await http.get(
        Uri.parse("$_kBaseUrl/user/me"),
        headers: {"Authorization": "Bearer $token"},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["isProfileComplete"] != true) {
          _nameCtrl.text  = data["name"]  ?? "";
          _emailCtrl.text = data["email"] ?? "";
          Future.delayed(const Duration(milliseconds: 400), () {
            if (mounted) setState(() => _showProfilePopup = true);
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _submitProfile() async {
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    if (name.isEmpty || email.isEmpty || !email.contains("@")) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Enter valid name & email")));
      return;
    }
    setState(() => _savingProfile = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      final res = await http.put(
        Uri.parse("$_kBaseUrl/user/complete-profile"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"name": name, "email": email}),
      );
      if (res.statusCode == 200) {
        await prefs.setBool("profilePopupShown", true);
        setState(() => _showProfilePopup = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Profile updated ✓")));
      } else {
        throw Exception("Failed");
      }
    } catch (_) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Error saving profile")));
    } finally {
      setState(() => _savingProfile = false);
    }
  }

  // ── FIX: _getUserCity — fetches city from /user/me and stores normalised ────
  // Called only from _initLocation(), never called directly anywhere else.
  Future<void> _getUserCity() async {
    try {
      final token = await _token();
      if (token == null) {
        // No token — mark as loaded so the section renders with all cities
        if (mounted) setState(() => _cityLoaded = true);
        return;
      }

      final res = await http.get(
        Uri.parse("$_kBaseUrl/user/me"),
        headers: {"Authorization": "Bearer $token"},
      );

      print("USER API RESPONSE: ${res.body}");

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final rawCity = data["city"]?.toString().trim() ?? "";
        setState(() {
          // ── FIX: store both the raw value and the normalised (lowercase)
          //         version so the comparison in _buildExploreAreas is robust.
          _currentCityNormalised = rawCity.toLowerCase();
          _cityLoaded = true;
        });
        print("✅ CURRENT CITY SET: $rawCity (normalised: $_currentCityNormalised)");
      } else {
        // Non-200 — still mark loaded so UI doesn't stay in shimmer forever
        setState(() => _cityLoaded = true);
      }
    } catch (e) {
      print("_getUserCity error: $e");
      // On error mark as loaded — fall back to showing all cities
      if (mounted) setState(() => _cityLoaded = true);
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: GestureDetector(
        onTap: () => _searchFocus.unfocus(),
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildHeader()),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _buildCategories(),
                      _buildRecommended(),
                      const SizedBox(height: 8),
                      _buildBudgetSection(),
                      const SizedBox(height: 8),
                      _buildInstantMoveIn(),
                      const SizedBox(height: 8),
                      _buildSharingType(),
                      const SizedBox(height: 8),
                      _buildOwnerCTA(),
                      const SizedBox(height: 8),
                      _buildPgWithFood(),
                      const SizedBox(height: 8),
                      _buildPopularRightNow(),
                      const SizedBox(height: 8),
                      _buildExploreAreas(),
                      SizedBox(
                          height: 24 + MediaQuery.of(context).padding.bottom),
                    ],
                  ),
                ),
              ],
            ),
            if (_showHistory && _history.isNotEmpty) _buildHistoryOverlay(),
            if (_showProfilePopup) _buildProfilePopup(),
          ],
        ),
      ),
    );
  }

  // ─── HEADER ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    final sw = MediaQuery.of(context).size.width;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: kPrimary,
        borderRadius: BorderRadius.only(
          bottomLeft:  Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top row ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  const Text(
                    "Rent it",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PgOwnerNavigationScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                          color: kPrimaryDark,
                          borderRadius: BorderRadius.circular(20)),
                      child: const Text(
                        "Post PG",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── Search bar ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LocationScreen()),
                ),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Search PG by locality, college or office area",
                          style: TextStyle(
                              color: Color(0xFF9CA3AF), fontSize: 12.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Hero row ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "PG hunting,\nmade easy.",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              height: 1.25),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "From budget to premium, explore PGs\nthat match your vibe and make everyday\nliving better.",
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              height: 1.5),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 9),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border:
                                Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Text(
                            "Explore",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── PG CATEGORIES ─────────────────────────────────────────────────────────
  Widget _buildCategories() {
    final cats = [
      {
        "label": "Mens PG",
        "icon": Icons.person_outline,
        "color": const Color(0xFFE3F2FD),
        "pgFor": "Boys"
      },
      {
        "label": "Womens PG",
        "icon": Icons.person_2_outlined,
        "color": const Color(0xFFFCE4EC),
        "pgFor": "Girls"
      },
      {
        "label": "Unisex",
        "icon": Icons.groups_outlined,
        "color": const Color(0xFFFFF3E0),
        "pgFor": "Anyone"
      },
    ];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Row(
        children: List.generate(cats.length, (i) {
          final c = cats[i];
          return Expanded(
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AllPropertiesScreen(
                      queryParams: {"pgFor": c["pgFor"].toString()}),
                ),
              ),
              child: Container(
                margin: EdgeInsets.only(right: i < 2 ? 10 : 0),
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: c["color"] as Color,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Icon(c["icon"] as IconData,
                        size: 26, color: Colors.black54),
                    const SizedBox(height: 8),
                    Text(
                      c["label"] as String,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: kText),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ─── RECOMMENDED PGs ───────────────────────────────────────────────────────
  Widget _buildRecommended() {
    final items = _pgOnly.take(6).toList();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Recommended PGs",
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: kText),
          ),
          const SizedBox(height: 12),
          if (_loading)
            _shimmerCard(double.infinity, 220)
          else if (items.isEmpty)
            _emptyPlaceholder(150)
          else
            SizedBox(
              height: 240,
              child: PageView.builder(
                itemCount: items.length,
                itemBuilder: (_, i) =>
                    _recommendedCard(items[i] as Map<String, dynamic>),
              ),
            ),
        ],
      ),
    );
  }

  Widget _recommendedCard(Map<String, dynamic> p) {
    final imgs    = (p["images"] as List?)?.cast<dynamic>() ?? [];
    final imgUrl  = imgs.isNotEmpty ? _imageUrl(imgs[0]) : "";
    final sharing = p["sharingType"]?.toString() ??
        p["occupancy"]?.toString() ?? "";
    final price = _priceLabel(p);

    return GestureDetector(
      onTap: () {
        final id = int.tryParse(p["id"].toString());
        if (id != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => PropertyDetailScreen(propertyId: id)),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              imgUrl.isNotEmpty
                  ? Image.network(imgUrl,
                      width: double.infinity,
                      height: 240,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _noImg(240))
                  : _noImg(240),
              Container(
                height: 240,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7)
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              if (sharing.isNotEmpty)
                Positioned(
                  top: 12,
                  right: 12,
                  child: _simpleBadge("$sharing Sharing", kPrimary),
                ),
              Positioned(
                bottom: 42,
                left: 14,
                child: Text(
                  "$price / Per month",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold),
                ),
              ),
              Positioned(
                bottom: 14,
                left: 14,
                child: Row(
                  children: [
                    const Icon(Icons.location_on,
                        size: 14, color: Colors.white70),
                    const SizedBox(width: 4),
                    Text(
                      _address(p),
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── PG BY BUDGET ──────────────────────────────────────────────────────────
  Widget _buildBudgetSection() {
    final budgets = [
      {
        "label": "Under ₹5K",
        "range": "0-5000",
        "color": const Color(0xFF667EEA),
        "icon": Icons.home_outlined
      },
      {
        "label": "₹5K – ₹10K",
        "range": "5000-10000",
        "color": const Color(0xFF764BA2),
        "icon": Icons.apartment_outlined
      },
      {
        "label": "₹10K – ₹20K",
        "range": "10000-20000",
        "color": const Color(0xFFF093FB),
        "icon": Icons.villa_outlined
      },
      {
        "label": "₹20K+",
        "range": "20000-99999",
        "color": const Color(0xFF4FACFE),
        "icon": Icons.business_outlined
      },
    ];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "PG by Budget",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kText),
                ),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AllPropertiesScreen()),
                  ),
                  child: const Text(
                    "See all →",
                    style: TextStyle(
                        color: kPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Text(
              "Pick what suits your pocket",
              style: TextStyle(color: kText3, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: budgets.length,
              itemBuilder: (_, i) {
                final b = budgets[i];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AllPropertiesScreen(
                          queryParams: {"budget": b["range"].toString()}),
                    ),
                  ),
                  child: Container(
                    width: 130,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          (b["color"] as Color).withOpacity(0.85),
                          (b["color"] as Color)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -10,
                          right: -10,
                          child: Icon(b["icon"] as IconData,
                              size: 60,
                              color: Colors.white.withOpacity(0.15)),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                b["label"] as String,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                "PGs available",
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── INSTANT MOVE-IN ───────────────────────────────────────────────────────
  Widget _buildInstantMoveIn() {
    final items = _pgOnly.take(5).toList();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Text(
              "Instant Move-In",
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: kText),
            ),
          ),
          const SizedBox(height: 2),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Text(
              "Handpicked properties for you",
              style: TextStyle(color: kText3, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            _shimmerCard(280, 180)
          else if (items.isEmpty)
            _emptyPlaceholder(140)
          else
            SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 16),
                itemCount: items.length,
                itemBuilder: (_, i) =>
                    _instantCard(items[i] as Map<String, dynamic>),
              ),
            ),
        ],
      ),
    );
  }

  Widget _instantCard(Map<String, dynamic> p) {
    final imgs     = (p["images"] as List?)?.cast<dynamic>() ?? [];
    final imgUrl   = imgs.isNotEmpty ? _imageUrl(imgs[0]) : "";
    final price    = _priceLabel(p);
    final name     = p["propertyName"]?.toString() ?? "PG";
    final addr     = _address(p);
    final gender   = (p["gender"] ?? p["preferredTenant"] ?? "").toString();
    final gLabel   = gender.toLowerCase().contains("boy")
        ? "MENS PG"
        : gender.toLowerCase().contains("girl")
            ? "WOMENS PG"
            : "CO-LIVING";
    final hasMeals = _hasFoodType(p);

    return GestureDetector(
      onTap: () {
        final id = int.tryParse(p["id"].toString());
        if (id != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => PropertyDetailScreen(propertyId: id)),
          );
        }
      },
      child: Container(
        width: 240,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.07),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              imgUrl.isNotEmpty
                  ? Image.network(imgUrl,
                      width: 240,
                      height: 200,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _noImg(200))
                  : _noImg(200),
              Container(
                width: 240,
                height: 200,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.75)
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Text(
                  "$price/ month",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
              ),
              Positioned(
                bottom: 52,
                left: 12,
                child: Text(
                  gLabel,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
              ),
              Positioned(
                bottom: 34,
                left: 12,
                right: 12,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
              Positioned(
                bottom: 12,
                left: 12,
                child: Text(
                  addr,
                  style:
                      const TextStyle(color: Colors.white60, fontSize: 10),
                ),
              ),
              if (hasMeals)
                Positioned(
                  top: 12,
                  right: 12,
                  child: _simpleBadge("With Food", kOrange),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── SHARING TYPE ──────────────────────────────────────────────────────────
  Widget _buildSharingType() {
    final types = [
      {
        "label": "Private Room",
        "type": "Single room",
        "color": const Color(0xFF667EEA),
        "icon": Icons.single_bed_outlined,
      },
      {
        "label": "Double Sharing",
        "type": "Double sharing",
        "color": const Color(0xFF764BA2),
        "icon": Icons.bed_outlined,
      },
      {
        "label": "Triple Sharing",
        "type": "Three sharing",
        "color": const Color(0xFFEC4899),
        "icon": Icons.bedroom_child_outlined,
      },
      {
        "label": "Four Sharing",
        "type": "4 sharing",
        "color": const Color(0xFFF59E0B),
        "icon": Icons.groups_outlined,
      },
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Sharing Type",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: types.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.6,
            ),
            itemBuilder: (_, i) {
              final t = types[i];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AllPropertiesScreen(
                        queryParams: {"roomType": t["type"].toString()}),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: (t["color"] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(t["icon"] as IconData,
                          color: t["color"] as Color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t["label"].toString(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: t["color"] as Color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ─── OWNER CTA ─────────────────────────────────────────────────────────────
  Widget _buildOwnerCTA() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1EB6A8), Color(0xFF0D9488)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Are you a PG owner?",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...["Reach more tenants", "Zero brokerage", "Faster occupancy"]
                      .map((s) => Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Row(
                              children: [
                                const Text("• ",
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 16)),
                                Text(s,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 13)),
                              ],
                            ),
                          )),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const DashboardPage()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24)),
                      child: const Text(
                        "Post PG",
                        style: TextStyle(
                            color: kPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.apartment_rounded,
                    size: 70, color: Colors.white.withOpacity(0.3)),
                Icon(Icons.home_work_outlined,
                    size: 30, color: Colors.white.withOpacity(0.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── PG WITH FOOD ──────────────────────────────────────────────────────────
  Widget _buildPgWithFood() {
    final items = _withFood.take(6).toList();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "PG with Food",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: kText),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AllPropertiesScreen()),
                ),
                child: const Text(
                  "See all →",
                  style: TextStyle(
                      color: kPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            "Explore meals-included stays",
            style: TextStyle(color: kText3, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (_loading)
            _shimmerCard(double.infinity, 280)
          else if (items.isEmpty)
            _emptyPlaceholder(120)
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              itemBuilder: (_, i) =>
                  _foodCardFull(items[i] as Map<String, dynamic>),
            ),
        ],
      ),
    );
  }

  Widget _foodCardFull(Map<String, dynamic> p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _foodCardImage(p, 200),
          _foodCardBody(p),
        ],
      ),
    );
  }

  Widget _foodCardImage(Map<String, dynamic> p, double height) {
    final images  = (p["images"] as List<dynamic>?) ?? [];
    final isSaved = _saved[p["id"]?.toString()] ?? false;
    final gender  = (p["gender"] ?? p["preferredTenant"] ?? "").toString().toLowerCase();
    final gLabel  = gender.contains("boy")
        ? "Boys"
        : gender.contains("girl")
            ? "Girls"
            : "Co-ed";
    final gColor  = gLabel == "Girls"
        ? kRed
        : gLabel == "Boys"
            ? kBlue
            : kPrimary;
    final gateVal = p["gateClosingTime"]?.toString() ?? "";
    final foodLbl = _foodLabel(p);

    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          child: images.isNotEmpty
              ? Image.network(
                  _imageUrl(images[0]),
                  height: height,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _noImg(height),
                )
              : _noImg(height),
        ),
        Positioned(
          top: 10,
          left: 10,
          child: _iconBadge(
            gLabel,
            gColor,
            icon: gLabel == "Girls"
                ? Icons.female
                : gLabel == "Boys"
                    ? Icons.male
                    : Icons.people,
          ),
        ),
        Positioned(
          top: 10,
          left: gLabel.length * 7 + 52.0,
          child: _iconBadge(foodLbl, kOrange, icon: Icons.restaurant_outlined),
        ),
        if (gateVal == "24 Hours")
          Positioned(
            top: 46,
            left: 10,
            child: _iconBadge("24Hr Gate", Colors.black54,
                icon: Icons.lock_open_outlined),
          ),
        if (p["isDraft"] != true)
          Positioned(
            top: 10,
            right: 44,
            child: _iconBadge("Verified", Colors.black54.withOpacity(0.75),
                icon: Icons.verified),
          ),
        Positioned(
          bottom: 10,
          left: 10,
          child: _iconBadge(_timeAgo(p["createdAt"]?.toString()), Colors.black54),
        ),
        if (images.length > 1)
          Positioned(
            bottom: 10,
            right: 44,
            child: _iconBadge("${images.length} photos", Colors.black54,
                icon: Icons.photo_library_outlined),
          ),
        Positioned(
          top: 6,
          right: 6,
          child: Column(
            children: [
              _iconCircleBtn(
                isSaved ? Icons.favorite : Icons.favorite_border,
                color: isSaved ? kRed : Colors.white,
                bgColor: isSaved ? Colors.white : Colors.black38,
                onTap: () => setState(
                    () => _saved[p["id"].toString()] = !isSaved),
              ),
              const SizedBox(height: 6),
              _iconCircleBtn(
                Icons.share_outlined,
                color: Colors.white,
                bgColor: Colors.black38,
                onTap: () {},
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _foodCardBody(Map<String, dynamic> p) {
    final price      = _priceLabel(p);
    final roomType   = _jsonText(p["roomType"]);
    final deposit    = int.tryParse(p["deposit"]?.toString() ?? "") ?? 0;
    final hasWifi    = _hasAmenity(p, "wifi");
    final hasAC      = _hasAmenity(p, "ac");
    final gateTime   = p["gateClosingTime"]?.toString() ?? "";
    final amenities  = _parseJson(p["societyAmenities"]);
    final title      = p["propertyName"]?.toString().trim().isNotEmpty == true
        ? p["propertyName"].toString().trim()
        : "PG Accommodation";
    final addr       = _addressFull(p);
    final foodLbl    = _foodLabel(p);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: kText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    price,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: kPrimary,
                    ),
                  ),
                  const Text(
                    "/month",
                    style: TextStyle(fontSize: 10, color: kText3),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const Icon(Icons.location_on, size: 12, color: kPrimary),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  addr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: kText2),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: deposit == 0
                ? const Row(
                    children: [
                      Icon(Icons.money_off, size: 12, color: kPrimary),
                      SizedBox(width: 3),
                      Text(
                        "No deposit",
                        style: TextStyle(
                          fontSize: 11,
                          color: kPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined,
                          size: 12, color: kText3),
                      const SizedBox(width: 3),
                      Text(
                        "₹${_inr(deposit)} deposit",
                        style: const TextStyle(fontSize: 11, color: kText3),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              if (roomType != null)
                _iChip(
                  Icons.bed_outlined,
                  roomType.split(",")[0].trim(),
                  kPrimaryLight,
                  kPrimaryDark,
                ),
              _iChip(
                Icons.restaurant_outlined,
                foodLbl,
                const Color(0xFFFFF3E0),
                const Color(0xFFB45309),
              ),
              if (hasWifi)
                _iChip(
                  Icons.wifi,
                  "WiFi",
                  const Color(0xFFEFF6FF),
                  const Color(0xFF1D4ED8),
                ),
              if (hasAC)
                _iChip(
                  Icons.ac_unit,
                  "AC",
                  const Color(0xFFEFF6FF),
                  const Color(0xFF1D4ED8),
                ),
              if (gateTime == "24 Hours")
                _iChip(
                  Icons.lock_open_outlined,
                  "24Hr Gate",
                  const Color(0xFFF0FDF4),
                  const Color(0xFF166534),
                ),
              if (p["petAllowed"] == true)
                _iChip(
                  Icons.pets,
                  "Pet OK",
                  const Color(0xFFFFF7ED),
                  const Color(0xFFC2410C),
                ),
              if (p["femaleCaretaker"] == true)
                _iChip(
                  Icons.security,
                  "Female Guard",
                  const Color(0xFFFDF2F8),
                  const Color(0xFF9D174D),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (amenities.isNotEmpty)
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: amenities
                  .take(3)
                  .map((a) => _tagChip(a.toString()))
                  .toList(),
            ),
          const SizedBox(height: 8),
          const Divider(color: kBorder, height: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    final id = int.tryParse(p["id"].toString());
                    if (id != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PropertyDetailScreen(propertyId: id),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kBorder, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text(
                    "View Details",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kText,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final mobile = p["mobileNo"]?.toString();
                    if (mobile != null && mobile.isNotEmpty) {
                      final uri = Uri.parse("tel:$mobile");
                      if (await canLaunchUrl(uri)) await launchUrl(uri);
                    }
                  },
                  icon: const Icon(Icons.call_outlined,
                      size: 14, color: Colors.white),
                  label: const Text(
                    "Contact",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── POPULAR RIGHT NOW ─────────────────────────────────────────────────────
  Widget _buildPopularRightNow() {
    final items = _pgOnly.take(6).toList();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Popular Right Now",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: kText),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AllPropertiesScreen()),
                ),
                child: const Text(
                  "See all",
                  style: TextStyle(
                      color: kPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.72),
              itemCount: 6,
              itemBuilder: (_, __) => _shimmerCard(double.infinity, 120),
            )
          else if (items.isEmpty)
            _emptyPlaceholder(120)
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.72,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) =>
                  _popularCard(items[i] as Map<String, dynamic>),
            ),
        ],
      ),
    );
  }

  Widget _popularCard(Map<String, dynamic> p) {
    final imgs   = (p["images"] as List?)?.cast<dynamic>() ?? [];
    final imgUrl = imgs.isNotEmpty ? _imageUrl(imgs[0]) : "";
    final price  = _priceLabel(p);
    final addr   = _address(p);

    return GestureDetector(
      onTap: () {
        final id = int.tryParse(p["id"].toString());
        if (id != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => PropertyDetailScreen(propertyId: id)),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
              child: imgUrl.isNotEmpty
                  ? Image.network(imgUrl,
                      height: 90,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _noImg(90))
                  : _noImg(90),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 6, 7, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$price / month",
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: kText),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    addr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9, color: kText3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── EXPLORE AREAS ─────────────────────────────────────────────────────────
  // ── FIX: Show shimmer while city is loading; once loaded, exclude the
  //         user's current city and always show exactly 3 cities. ─────────────
  Widget _buildExploreAreas() {
    // While city hasn't been fetched yet, show a loading shimmer row
    if (!_cityLoaded) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 14, 0, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Text(
                "Explore More Areas",
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: kText),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 16),
                itemCount: 3,
                itemBuilder: (_, __) => _shimmerCard(150, 100),
              ),
            ),
          ],
        ),
      );
    }

    // ── FIX: Filter out only the user's current city (case-insensitive).
    //         Always show at most 3 cities from the remaining list. ──────────
final citiesToShow = _allExploreCities
    .where((c) =>
        _currentCityNormalised == null ||
        _currentCityNormalised!.isEmpty ||
        c.toLowerCase().trim() != _currentCityNormalised)
    .take(3)
    .toList();

    // If somehow all cities were filtered (shouldn't happen), show nothing
    if (citiesToShow.isEmpty) return const SizedBox.shrink();

    final colors = [
      [const Color(0xFF1EB6A8), const Color(0xFF0D9488)],
      [const Color(0xFF667EEA), const Color(0xFF764BA2)],
      [const Color(0xFFF093FB), const Color(0xFFF5576C)],
      [const Color(0xFF4FACFE), const Color(0xFF00F2FE)],
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Text(
              "Explore More Areas",
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: kText),
            ),
          ),
          const SizedBox(height: 2),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Text(
              "Explore PGs based on popular Areas",
              style: TextStyle(color: kText3, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: citiesToShow.length,
              itemBuilder: (_, i) {
                final city     = citiesToShow[i];
                final c        = colors[i % colors.length];
                final hasProps = _pgOnly.any((p) =>
                    (p as Map)["city"]?.toString().toLowerCase() ==
                    city.toLowerCase());
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AllPropertiesScreen(queryParams: {"city": city}),
                    ),
                  ),
                  child: Container(
                    width: 150,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: c,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -10,
                          bottom: -10,
                          child: Icon(Icons.location_city_outlined,
                              size: 70,
                              color: Colors.white.withOpacity(0.15)),
                        ),
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                city,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                              ),
                              if (hasProps)
                                const Text(
                                  "PGs available",
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 10),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── PROFILE POPUP ─────────────────────────────────────────────────────────
  Widget _buildProfilePopup() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Complete Your Profile",
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    hintText: "Your name",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: "Your email",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _savingProfile ? null : _submitProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _savingProfile
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            "Submit",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      setState(() => _showProfilePopup = false),
                  child: const Text("Skip for now",
                      style: TextStyle(color: kText3)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── HISTORY OVERLAY ───────────────────────────────────────────────────────
  Widget _buildHistoryOverlay() {
    final top = MediaQuery.of(context).padding.top + 52.0;
    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Material(
        elevation: 8,
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Recent Searches",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  GestureDetector(
                    onTap: _clearHistory,
                    child: const Text(
                      "Clear all",
                      style: TextStyle(
                          color: kPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _history.length,
              itemBuilder: (_, i) {
                final item = _history[i];
                return InkWell(
                  onTap: () => _performSearch(item),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.history,
                            size: 16, color: kText3),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _removeHistoryItem(item),
                          child: const Icon(Icons.close,
                              size: 16, color: kText3),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ─── SHARED WIDGETS ────────────────────────────────────────────────────────
  Widget _noImg(double h) => Container(
        height: h,
        width: double.infinity,
        color: kPrimaryLight,
        child: const Center(
          child: Icon(Icons.apartment_outlined, size: 32, color: kPrimary),
        ),
      );

  Widget _simpleBadge(String label, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(
          label,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600),
        ),
      );

  Widget _iconBadge(String label, Color bg, {IconData? icon}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 11, color: Colors.white),
              const SizedBox(width: 3),
            ],
            Text(
              label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );

  Widget _iChip(IconData icon, String label, Color bg, Color textColor) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: textColor),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      );

  Widget _tagChip(String label) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: kBg,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: kText2,
        ),
      ),
    );
  }

  Widget _iconCircleBtn(
    IconData icon, {
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Center(child: Icon(icon, color: color, size: 15)),
        ),
      );

  Widget _shimmerCard(double w, double h) => Container(
        width: w,
        height: h,
        margin: const EdgeInsets.only(right: 12, bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFEEF0F3),
          borderRadius: BorderRadius.circular(16),
        ),
      );

  Widget _emptyPlaceholder(double h) => Container(
        height: h,
        width: double.infinity,
        decoration: BoxDecoration(
            color: kPrimaryLight,
            borderRadius: BorderRadius.circular(14)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.apartment_outlined, size: 32, color: kPrimary),
            SizedBox(height: 8),
            Text(
              "No properties found",
              style: TextStyle(color: kText3, fontSize: 12),
            ),
          ],
        ),
      );

  static const Color kPrimaryDark = Color(0xFF0D9488);
}