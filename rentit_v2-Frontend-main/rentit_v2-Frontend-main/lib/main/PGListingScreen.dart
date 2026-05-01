// PGListingScreen.dart
// ✅ FULL A-TO-Z CODE — matches the design exactly

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';

const String _pgBaseUrl = "http://10.119.213.103:5000";

// ─────────────────────────────────────────────────────────────
//  MODEL
// ─────────────────────────────────────────────────────────────
class PGListingModel {
  final int id;
  final String name;
  final String city;
  final String locality;
  final double rent;
  final bool foodIncluded;
  final String gender;
  final List<dynamic> images;
  final String sharingType;
  final List<Map<String, dynamic>> sharingOptions;
  final List<String> amenities;
  final String postedAgo;

  PGListingModel({
    required this.id,
    required this.name,
    required this.city,
    required this.locality,
    required this.rent,
    required this.foodIncluded,
    required this.gender,
    required this.images,
    required this.sharingType,
    required this.sharingOptions,
    required this.amenities,
    required this.postedAgo,
  });

  factory PGListingModel.fromJson(Map<String, dynamic> j) {
    // Parse sharing options from roomType JSON
    List<Map<String, dynamic>> options = [];
    if (j["roomType"] != null) {
      try {
        final rt = j["roomType"] is String
            ? jsonDecode(j["roomType"])
            : j["roomType"];
        if (rt is Map) {
          rt.forEach((key, value) {
            if (value != null) {
              options.add({"type": key, "price": value});
            }
          });
        }
      } catch (_) {}
    }

    // Parse amenities from pgAmenities JSON
    List<String> amen = [];
    if (j["pgAmenities"] != null) {
      try {
        final a = j["pgAmenities"] is String
            ? jsonDecode(j["pgAmenities"])
            : j["pgAmenities"];
        if (a is List) {
          amen = a.map((e) => e.toString()).toList();
        } else if (a is Map) {
          a.forEach((k, v) {
            if (v == true) amen.add(k.toString());
          });
        }
      } catch (_) {}
    }

    // Format time posted
    String ago = "Just now";
    if (j["createdAt"] != null) {
      try {
        final created = DateTime.parse(j["createdAt"]);
        final diff = DateTime.now().difference(created);
        if (diff.inDays > 0) {
          ago = "${diff.inDays}d ago";
        } else if (diff.inHours > 0) {
          ago = "${diff.inHours}h ago";
        } else {
          ago = "${diff.inMinutes}m ago";
        }
      } catch (_) {}
    }

    // Gender label
    String genderRaw = (j["preferredTenant"] != null)
        ? (j["preferredTenant"] is Map
            ? (j["preferredTenant"]["gender"] ?? "Unisex").toString()
            : "Unisex")
        : (j["gender"] ?? "Unisex").toString();

    String genderLabel = genderRaw.toLowerCase() == "male"
        ? "Mens"
        : genderRaw.toLowerCase() == "female"
            ? "Womens"
            : "Unisex";

    return PGListingModel(
      id: j["id"] ?? 0,
      name: j["propertyName"] ?? "PG Accommodation",
      city: j["city"] ?? "",
      locality: j["locality"] ?? "",
      rent: (j["rent"] ?? 0).toDouble(),
      foodIncluded: j["foodIncluded"] ?? false,
      gender: genderLabel,
      images: j["images"] ?? [],
      sharingType: j["sharingType"]?["type"] ?? "Single",
      sharingOptions: options,
      amenities: amen,
      postedAgo: ago,
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  SCREEN
// ─────────────────────────────────────────────────────────────
class PGListingScreen extends StatefulWidget {
  final String type; // "Mens PG" | "Womens PG" | "Co-living"

  const PGListingScreen({super.key, required this.type});

  @override
  State<PGListingScreen> createState() => _PGListingScreenState();
}

class _PGListingScreenState extends State<PGListingScreen> {
  List<PGListingModel> _all = [];
  List<PGListingModel> _filtered = [];
  bool _loading = true;
  String? _error;

  // Filter state
  String _sortBy = "default";
  bool _withFood = false;
  String _genderFilter = "all";
  RangeValues _budgetRange = const RangeValues(0, 50000);
  bool _showSortSheet = false;
  bool _showFilterSheet = false;
  bool _showGenderSheet = false;

  @override
  void initState() {
    super.initState();
    _fetchPGs();
  }

  // ── FETCH ────────────────────────────────────────────────────
Future<void> _fetchPGs() async {
  if (!mounted) return;

  setState(() {
    _loading = true;
    _error = null;
  });

  try {
    final res = await http.get(
      Uri.parse("$_pgBaseUrl/property/all"),
    );

    if (!mounted) return; // ✅ ADD THIS

final decoded = jsonDecode(res.body);

final List list = decoded is List
    ? decoded
    : decoded["data"] ?? [];

final allPGs = list
    .where((p) =>
  (p["propertyType"] ?? "")
      .toString()
      .toLowerCase()
      .contains("pg")
)
    .map((p) => PGListingModel.fromJson(p))
    .toList();

    if (!mounted) return; // ✅ ADD THIS

    setState(() {
      _all = allPGs;
      _applyFilters();
      _loading = false;
    });
  } catch (e) {
    if (!mounted) return; // ✅ ADD THIS

    setState(() {
      _error = e.toString();
      _loading = false;
    });
  }
}

  // ── FILTER ───────────────────────────────────────────────────
  void _applyFilters() {
    List<PGListingModel> result = List.from(_all);

    // Category filter (from home screen tab)
    if (widget.type == "Mens PG") {
      result = result.where((p) => p.gender.toLowerCase() == "mens").toList();
    } else if (widget.type == "Womens PG") {
      result = result.where((p) => p.gender.toLowerCase() == "womens").toList();
    }

    // Food filter
    if (_withFood) {
      result = result.where((p) => p.foodIncluded).toList();
    }

    // Gender chip filter
    if (_genderFilter != "all") {
      result = result
          .where((p) => p.gender.toLowerCase() == _genderFilter.toLowerCase())
          .toList();
    }

    // Sort
    if (_sortBy == "low") {
      result.sort((a, b) => a.rent.compareTo(b.rent));
    } else if (_sortBy == "high") {
      result.sort((a, b) => b.rent.compareTo(a.rent));
    }

    setState(() => _filtered = result);
  }

  // ── IMAGE URL ────────────────────────────────────────────────
  String _imgUrl(dynamic img) {
    if (img == null || img.toString().isEmpty) {
      return "https://via.placeholder.com/400x300?text=No+Image";
    }
    if (img.toString().startsWith("http")) return img.toString();
    return "$_pgBaseUrl/${img.toString()}";
  }

  // ── FORMAT PRICE ─────────────────────────────────────────────
  String _fmt(double v) {
    if (v >= 1000) {
      final k = (v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1);
      return "₹${k}k";
    }
    return "₹${v.toInt()}";
  }

  // ─────────────────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(
        children: [
          _appBar(),
          _filterBar(),
          _resultCount(),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF1EB6A8)))
                : _error != null
                    ? _errorView()
                    : _filtered.isEmpty
                        ? _emptyView()
                        : RefreshIndicator(
                            color: const Color(0xFF1EB6A8),
                            onRefresh: _fetchPGs,
                            child: ListView.builder(
                              padding: const EdgeInsets.only(
                                  top: 8, bottom: 24),
                              itemCount: _filtered.length,
                              itemBuilder: (_, i) =>
                                  _PGCard(
                                    pg: _filtered[i],
                                    imgUrl: _imgUrl,
                                    fmtPrice: _fmt,
                                  ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  // ── APP BAR ──────────────────────────────────────────────────
  Widget _appBar() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 4,
        right: 16,
        bottom: 12,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _showSearchBar(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search,
                            color: Colors.grey, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Search PG in "${widget.type}"',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSearchBar(BuildContext context) {
    showSearch(
      context: context,
      delegate: _PGSearchDelegate(_all, _imgUrl, _fmt),
    );
  }

  // ── FILTER BAR ───────────────────────────────────────────────
  Widget _filterBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _filterChip(
              icon: Icons.sort,
              label: "Sort",
              active: _sortBy != "default",
              onTap: () => _openSortSheet(),
            ),
            const SizedBox(width: 8),
            _filterChip(
              icon: Icons.tune,
              label: "Filters",
              active: false,
              onTap: () => _openFilterSheet(),
            ),
            const SizedBox(width: 8),
            _filterChip(
              icon: Icons.restaurant,
              label: "With Food",
              active: _withFood,
              onTap: () {
                setState(() => _withFood = !_withFood);
                _applyFilters();
              },
            ),
            const SizedBox(width: 8),
            _filterChip(
              icon: Icons.people_outline,
              label: "Gender",
              active: _genderFilter != "all",
              onTap: () => _openGenderSheet(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1EB6A8) : Colors.white,
          border: Border.all(
            color: active
                ? const Color(0xFF1EB6A8)
                : const Color(0xFFDDDDDD),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 15,
                color: active ? Colors.white : Colors.black87),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: active ? Colors.white : Colors.black87,
              ),
            ),
            if (active) ...[
              const SizedBox(width: 4),
              const Icon(Icons.close, size: 13, color: Colors.white),
            ],
          ],
        ),
      ),
    );
  }

  // ── RESULT COUNT ─────────────────────────────────────────────
  Widget _resultCount() {
    return Container(
      color: const Color(0xFFF5F5F5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Text(
            "${_filtered.length} PGs in ${widget.type}",
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF444444),
            ),
          ),
        ],
      ),
    );
  }

  // ── SORT SHEET ───────────────────────────────────────────────
  void _openSortSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Sort By",
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...[
              ("default", "Relevance"),
              ("low", "Price: Low to High"),
              ("high", "Price: High to Low"),
            ].map((opt) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Radio<String>(
                    value: opt.$1,
                    groupValue: _sortBy,
                    activeColor: const Color(0xFF1EB6A8),
                    onChanged: (v) {
                      setState(() => _sortBy = v!);
                      _applyFilters();
                      Navigator.pop(context);
                    },
                  ),
                  title: Text(opt.$2),
                  onTap: () {
                    setState(() => _sortBy = opt.$1);
                    _applyFilters();
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }

  // ── FILTER SHEET ─────────────────────────────────────────────
  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Filters",
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _withFood = false;
                        _genderFilter = "all";
                        _sortBy = "default";
                      });
                      _applyFilters();
                      Navigator.pop(context);
                    },
                    child: const Text("Reset",
                        style: TextStyle(color: Color(0xFF1EB6A8))),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text("Budget Range",
                  style: TextStyle(fontWeight: FontWeight.w600)),
              RangeSlider(
                values: _budgetRange,
                min: 0,
                max: 50000,
                divisions: 50,
                activeColor: const Color(0xFF1EB6A8),
                labels: RangeLabels(
                  "₹${_budgetRange.start.toInt()}",
                  "₹${_budgetRange.end.toInt()}",
                ),
                onChanged: (v) {
                  setLocal(() => _budgetRange = v);
                  setState(() => _budgetRange = v);
                  _applyFilters();
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Food Included"),
                value: _withFood,
                activeColor: const Color(0xFF1EB6A8),
                onChanged: (v) {
                  setLocal(() => _withFood = v);
                  setState(() => _withFood = v);
                  _applyFilters();
                },
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1EB6A8),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text("Apply Filters",
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ── GENDER SHEET ─────────────────────────────────────────────
  void _openGenderSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Gender",
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...[
              ("all", "All"),
              ("mens", "Mens PG"),
              ("womens", "Womens PG"),
              ("unisex", "Unisex / Co-living"),
            ].map((opt) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Radio<String>(
                    value: opt.$1,
                    groupValue: _genderFilter,
                    activeColor: const Color(0xFF1EB6A8),
                    onChanged: (v) {
                      setState(() => _genderFilter = v!);
                      _applyFilters();
                      Navigator.pop(context);
                    },
                  ),
                  title: Text(opt.$2),
                  onTap: () {
                    setState(() => _genderFilter = opt.$1);
                    _applyFilters();
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }

  // ── EMPTY / ERROR VIEWS ──────────────────────────────────────
  Widget _emptyView() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.home_work_outlined,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text("No PGs found",
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text("Try adjusting your filters",
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );

  Widget _errorView() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(_error ?? "Something went wrong",
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchPGs,
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1EB6A8)),
              child: const Text("Retry",
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────
//  PG CARD WIDGET
// ─────────────────────────────────────────────────────────────
class _PGCard extends StatefulWidget {
  final PGListingModel pg;
  final String Function(dynamic) imgUrl;
  final String Function(double) fmtPrice;

  const _PGCard({
    required this.pg,
    required this.imgUrl,
    required this.fmtPrice,
  });

  @override
  State<_PGCard> createState() => _PGCardState();
}

class _PGCardState extends State<_PGCard> {
  int _currentImg = 0;
  bool _liked = false;

  @override
  Widget build(BuildContext context) {
    final pg = widget.pg;
    final images = pg.images.isEmpty
        ? [""]
        : pg.images;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── IMAGE CAROUSEL ─────────────────────────────────
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
            child: Stack(
              children: [
                /// Carousel
                CarouselSlider.builder(
                  itemCount: images.length,
                  itemBuilder: (_, i, __) => Image.network(
                    widget.imgUrl(images[i]),
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 220,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.image,
                          color: Colors.grey, size: 40),
                    ),
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        height: 220,
                        color: Colors.grey.shade100,
                        child: const Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFF1EB6A8), strokeWidth: 2),
                        ),
                      );
                    },
                  ),
                  options: CarouselOptions(
                    height: 220,
                    viewportFraction: 1.0,
                    enableInfiniteScroll: images.length > 1,
                    onPageChanged: (i, _) =>
                        setState(() => _currentImg = i),
                  ),
                ),

                /// Gradient overlay
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.55),
                        ],
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),

                /// Posted time badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      pg.postedAgo,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),

                /// Like + Share buttons
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    children: [
                      _iconBubble(
                        Icons.share_outlined,
                        onTap: () {},
                      ),
                      const SizedBox(width: 8),
                      _iconBubble(
                        _liked
                            ? Icons.favorite
                            : Icons.favorite_border,
                        iconColor:
                            _liked ? Colors.red : Colors.white,
                        onTap: () =>
                            setState(() => _liked = !_liked),
                      ),
                    ],
                  ),
                ),

                /// Price overlay (bottom left)
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "₹${pg.rent.toInt()} /month",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                /// Dot indicators
                if (images.length > 1)
                  Positioned(
                    bottom: 10,
                    right: 12,
                    child: Row(
                      children: List.generate(
                        images.length > 5 ? 5 : images.length,
                        (i) => Container(
                          width: _currentImg == i ? 14 : 6,
                          height: 6,
                          margin:
                              const EdgeInsets.only(left: 3),
                          decoration: BoxDecoration(
                            color: _currentImg == i
                                ? Colors.white
                                : Colors.white54,
                            borderRadius:
                                BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // ── DETAILS ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Food + Gender badges
                Row(
                  children: [
                    _badge(
                      icon: Icons.restaurant,
                      label: pg.foodIncluded
                          ? "Food Included"
                          : "No Food",
                      color: pg.foodIncluded
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFFFF3E0),
                      textColor: pg.foodIncluded
                          ? Colors.green
                          : Colors.orange,
                      iconColor: pg.foodIncluded
                          ? Colors.green
                          : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    _badge(
                      icon: pg.gender.toLowerCase() == "mens"
                          ? Icons.man
                          : pg.gender.toLowerCase() == "womens"
                              ? Icons.woman
                              : Icons.people,
                      label: pg.gender,
                      color: const Color(0xFFE3F2FD),
                      textColor: Colors.blue,
                      iconColor: Colors.blue,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Title
                Text(
                  pg.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),

                const SizedBox(height: 6),

                // Location
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 15, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        "${pg.locality}, ${pg.city}",
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                // ── SHARING OPTIONS ───────────────────────────
                if (pg.sharingOptions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    "SHARING OPTIONS",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: pg.sharingOptions
                        .take(3)
                        .map((opt) => _sharingChip(
                              label: opt["type"].toString(),
                              price: widget.fmtPrice(
                                  (opt["price"] ?? 0).toDouble()),
                            ))
                        .toList()
                      ..addAll(
                        pg.sharingOptions.length > 3
                            ? [
                                _moreChip(
                                    "+${pg.sharingOptions.length - 3} more")
                              ]
                            : [],
                      ),
                  ),
                ],

                // ── AMENITIES ─────────────────────────────────
                if (pg.amenities.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    children: pg.amenities
                        .take(4)
                        .map((a) => _amenityChip(a))
                        .toList()
                      ..addAll(
                        pg.amenities.length > 4
                            ? [
                                _amenityChip(
                                    "+${pg.amenities.length - 4} more",
                                    more: true)
                              ]
                            : [],
                      ),
                  ),
                ],

                const SizedBox(height: 14),
                const Divider(height: 1, color: Color(0xFFF0F0F0)),
                const SizedBox(height: 12),

                // ── ACTION BUTTONS ────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          // Navigate to detail screen
                          // Navigator.push(context, MaterialPageRoute(
                          //   builder: (_) => PropertyDetailScreen(propertyId: pg.id),
                          // ));
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFF1EB6A8)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding:
                              const EdgeInsets.symmetric(vertical: 11),
                        ),
                        child: const Text(
                          "View Details",
                          style: TextStyle(
                            color: Color(0xFF1EB6A8),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // Contact owner action
                          _showContactDialog(context, pg);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1EB6A8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding:
                              const EdgeInsets.symmetric(vertical: 11),
                          elevation: 0,
                        ),
                        child: const Text(
                          "Contact Owner",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBubble(IconData icon,
      {VoidCallback? onTap, Color iconColor = Colors.white}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.35),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
    );
  }

  Widget _badge({
    required IconData icon,
    required String label,
    required Color color,
    required Color textColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textColor)),
        ],
      ),
    );
  }

  Widget _sharingChip({required String label, required String price}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E5E5)),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: "$label  ",
              style: const TextStyle(
                color: Color(0xFF555555),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            TextSpan(
              text: price,
              style: const TextStyle(
                color: Color(0xFF1EB6A8),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moreChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F8F7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF1EB6A8),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _amenityChip(String label, {bool more = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: more
            ? const Color(0xFFE8F8F7)
            : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: more ? const Color(0xFF1EB6A8) : Colors.grey,
          fontWeight: more ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  void _showContactDialog(BuildContext context, PGListingModel pg) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.phone_in_talk,
                color: Color(0xFF1EB6A8), size: 40),
            const SizedBox(height: 12),
            Text(pg.name,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text("${pg.locality}, ${pg.city}",
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.call, color: Colors.white),
                label: const Text("Call Owner",
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1EB6A8),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.chat_bubble_outline,
                    color: Color(0xFF1EB6A8)),
                label: const Text("Message",
                    style: TextStyle(color: Color(0xFF1EB6A8))),
                style: OutlinedButton.styleFrom(
                  side:
                      const BorderSide(color: Color(0xFF1EB6A8)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  SEARCH DELEGATE
// ─────────────────────────────────────────────────────────────
class _PGSearchDelegate extends SearchDelegate<String> {
  final List<PGListingModel> all;
  final String Function(dynamic) imgUrl;
  final String Function(double) fmtPrice;

  _PGSearchDelegate(this.all, this.imgUrl, this.fmtPrice);

  @override
  ThemeData appBarTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(color: Colors.grey),
      ),
    );
  }

  @override
  String get searchFieldLabel => "Search PG by locality or name...";

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () => query = "",
          ),
      ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, ""),
      );

  @override
  Widget buildResults(BuildContext context) => _buildList();

  @override
  Widget buildSuggestions(BuildContext context) => _buildList();

  Widget _buildList() {
    final q = query.toLowerCase().trim();
    final results = q.isEmpty
        ? all
        : all.where((p) {
            return p.name.toLowerCase().contains(q) ||
                p.locality.toLowerCase().contains(q) ||
                p.city.toLowerCase().contains(q);
          }).toList();

    if (results.isEmpty) {
      return const Center(child: Text("No results found"));
    }

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (_, i) => _PGCard(
        pg: results[i],
        imgUrl: imgUrl,
        fmtPrice: fmtPrice,
      ),
    );
  }
}