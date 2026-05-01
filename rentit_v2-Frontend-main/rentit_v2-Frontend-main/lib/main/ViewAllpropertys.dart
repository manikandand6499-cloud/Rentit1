// // ViewAllpropertys.dart
// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:rentit/main/PropertyDetails.dart';

// import 'filter_model.dart';
// import 'filter_screen.dart';

// // ─── Constants ────────────────────────────────────────────────────────────────

// const String baseUrl       = 'http://10.119.213.103:5000';
// const int    kItemsPerPage = 8;

// // ─── Palette ──────────────────────────────────────────────────────────────────

// const Color kDark       = Color(0xFF1A2B40);
// const Color kGreen      = Color(0xFF0A7C66);
// const Color kGreenLight = Color(0xFFF0FAF4);
// const Color kGreenMid   = Color(0xFFD1FAE5);
// const Color kText       = Color(0xFF111827);
// const Color kText2      = Color(0xFF4B5563);
// const Color kText3      = Color(0xFF9CA3AF);
// const Color kBorder     = Color(0xFFE5E7EB);
// const Color kBg         = Color(0xFFF5F6F8);
// const Color kCard       = Colors.white;
// const Color kRed        = Color(0xFFEF4444);
// const Color kBlue       = Color(0xFF3B82F6);
// const Color kOrange     = Color(0xFFF59E0B);

// // ─── JSON / formatting helpers ────────────────────────────────────────────────

// List<dynamic> parseJson(dynamic val) {
//   if (val == null) return [];
//   if (val is bool) return [];
//   if (val is List) return val;
//   if (val is Map) return val.values.toList();
//   try {
//     final p = jsonDecode(val.toString());
//     return p is List ? p : [];
//   } catch (_) {
//     return [];
//   }
// }

// String? jsonText(dynamic val) {
//   if (val == null) return null;
//   if (val is String) return val;
//   final arr = parseJson(val);
//   return arr.isNotEmpty ? arr.join(', ') : null;
// }

// String formatIndian(int n) {
//   if (n <= 0) return '0';
//   if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}k';
//   return n.toString();
// }

// String formatIndianFull(int n) {
//   if (n <= 0) return '0';
//   final s = n.toString();
//   if (s.length <= 3) return s;
//   final last3 = s.substring(s.length - 3);
//   String rest  = s.substring(0, s.length - 3);
//   String result = '';
//   int count = 0;
//   for (int i = rest.length - 1; i >= 0; i--) {
//     result = rest[i] + result;
//     count++;
//     if (count == 2 && i != 0) { result = ',$result'; count = 0; }
//   }
//   return '$result,$last3';
// }

// String timeAgo(String? d) {
//   if (d == null) return '';
//   try {
//     final diff = DateTime.now().difference(DateTime.parse(d));
//     final days = diff.inDays;
//     if (days == 0) return 'Today';
//     if (days == 1) return '1 day ago';
//     if (days < 7)  return '$days days ago';
//     if (days < 30) { final w = (days / 7).floor(); return '$w week${w > 1 ? 's' : ''} ago'; }
//     final m = (days / 30).floor();
//     return '$m month${m > 1 ? 's' : ''} ago';
//   } catch (_) { return ''; }
// }

// bool _hasAmenity(Map p, String kw) {
//   final pgAm = p['pgAmenities'];
//   if (pgAm is Map) {
//     final key = kw.toLowerCase().replaceAll(' ', '');
//     if (key == 'wifi'        && pgAm['wifi']        == true) return true;
//     if (key == 'powerbackup' && pgAm['powerBackup'] == true) return true;
//     if (key == 'lift'        && pgAm['lift']        == true) return true;
//     if (key == 'mess'        && pgAm['mess']        == true) return true;
//   }
//   final rooms = parseJson(p['roomType']);
//   for (final r in rooms) {
//     final ams = parseJson((r as Map)['amenities']).join(' ').toLowerCase();
//     if (ams.contains(kw.toLowerCase())) return true;
//   }
//   final joined = [
//     ...parseJson(p['societyAmenities']),
//     ...parseJson(p['amenities']),
//   ].join(' ').toLowerCase();
//   return joined.contains(kw.toLowerCase());
// }

// String? _getPrice(Map p) {
//   final rooms = parseJson(p['roomType']);
//   if (rooms.isNotEmpty) {
//     final rent = double.tryParse((rooms[0] as Map)['rent']?.toString() ?? '');
//     if (rent != null && rent > 0) return '₹${formatIndian(rent.toInt())}';
//   }
//   final rent = double.tryParse(
//       (p['rent'] ?? p['expectedRent'])?.toString() ?? '');
//   if (rent != null && rent > 0) return '₹${formatIndian(rent.toInt())}';
//   return null;
// }

// String _getTitle(Map p) =>
//     p['propertyName']?.toString().trim().isNotEmpty == true
//         ? p['propertyName'].toString().trim()
//         : 'PG Accommodation';

// String _getAddress(Map p) {
//   final parts = [p['locality'], p['city']]
//       .where((e) => e != null && e.toString().trim().isNotEmpty)
//       .map((e) => e.toString().trim())
//       .toList();
//   return parts.isNotEmpty ? parts.join(', ') : (p['street']?.toString() ?? '');
// }

// // ─── FIXED: genderLabel now reads preferredTenant correctly ──────────────────
// // DB stores: ["Boys"], ["Girls"], ["Anyone"]
// String _genderLabel(Map p) {
//   final tenants = parseJson(p['preferredTenant'])
//       .map((e) => e.toString().toLowerCase().trim())
//       .toList();
//   if (tenants.contains('boys'))   return 'Boys';
//   if (tenants.contains('girls'))  return 'Girls';
//   if (tenants.contains('male'))   return 'Boys';
//   if (tenants.contains('female')) return 'Girls';
//   return 'Anyone';
// }

// String _initials(String? name) {
//   if (name == null || name.trim().isEmpty) return 'PG';
//   final parts = name.trim().split(' ');
//   if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
//   return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
// }

// Color _avatarColor(String? name) {
//   final colors = [
//     const Color(0xFFE91E63), const Color(0xFF9C27B0),
//     const Color(0xFF3F51B5), const Color(0xFF2196F3),
//     const Color(0xFF009688), const Color(0xFF4CAF50),
//     const Color(0xFFFF5722), const Color(0xFF795548),
//   ];
//   if (name == null) return colors[0];
//   return colors[name.codeUnitAt(0) % colors.length];
// }

// // ─── FIXED: Core filter logic matching DB schema exactly ─────────────────────

// List<dynamic> applyFilters(List<dynamic> properties, PgFilterModel f) {
//   return properties.where((raw) {
//     final p = raw as Map;

//     // ── City filter ───────────────────────────────────────────────────────────
//     if (f.city.isNotEmpty) {
//       final city = (p['city'] ?? '').toString().toLowerCase().trim();
//       if (city != f.city.toLowerCase().trim()) return false;
//     }

//     // ── Locality filter ───────────────────────────────────────────────────────
//     if (f.locality.isNotEmpty) {
//       final loc = (p['locality'] ?? '').toString().toLowerCase();
//       final str = (p['street']   ?? '').toString().toLowerCase();
//       final lmk = (p['landmark'] ?? '').toString().toLowerCase();
//       final q   = f.locality.toLowerCase();
//       if (!loc.contains(q) && !str.contains(q) && !lmk.contains(q))
//         return false;
//     }

//     // ── Free-text search ──────────────────────────────────────────────────────
//     if (f.search.isNotEmpty) {
//       final q   = f.search.toLowerCase();
//       final loc = (p['locality']     ?? '').toString().toLowerCase();
//       final str = (p['street']       ?? '').toString().toLowerCase();
//       final lmk = (p['landmark']     ?? '').toString().toLowerCase();
//       final nm  = (p['propertyName'] ?? '').toString().toLowerCase();
//       if (!loc.contains(q) && !str.contains(q) &&
//           !lmk.contains(q) && !nm.contains(q))
//         return false;
//     }

//     // ── PG For (pgFor) → DB field: preferredTenant ────────────────────────────
//     // DB stores ["Boys"], ["Girls"], ["Anyone"]
//     if (f.pgFor.isNotEmpty) {
//       final tenants = parseJson(p['preferredTenant'])
//           .map((e) => e.toString().toLowerCase().trim())
//           .toList();
//       final q = f.pgFor.toLowerCase().trim();
//       // 'anyone' matches everything
//       if (q != 'anyone') {
//         final matchAnyone = tenants.contains('anyone');
//         final matchDirect = tenants.contains(q);
//         if (!matchDirect && !matchAnyone) return false;
//       }
//     }

//     // ── Room Type (sharingTypes) → DB field: roomType[].sharing ──────────────
//     // DB roomType[].sharing values: "Single room", "Double sharing", "3 Sharing", "4+ Sharing"
//     if (f.sharingTypes.isNotEmpty) {
//       final rooms = parseJson(p['roomType']);
//       if (rooms.isEmpty) return false;
//       final hasSharingMatch = rooms.any((r) {
//         final sharing = (r as Map)['sharing']?.toString().toLowerCase().trim() ?? '';
//         return f.sharingTypes.any(
//           (s) => sharing.contains(s.toLowerCase().trim()) ||
//                  s.toLowerCase().trim().contains(sharing),
//         );
//       });
//       if (!hasSharingMatch) return false;
//     }

//     // Preferred Guests filter skipped because PgFilterModel has no preferredGuests getter.
//     // DB stores ["Students"], ["Working Professionals"], ["Anyone"]

//     // ── Availability → DB field: availableFrom (ISO date) ─────────────────────
//     if (f.availability.isNotEmpty) {
//       final avFrom = p['availableFrom']?.toString();
//       final now    = DateTime.now();
//       if (f.availability == 'Immediately') {
//         // availableFrom is today or in the past
//         if (avFrom != null && avFrom.isNotEmpty) {
//           final dt = DateTime.tryParse(avFrom);
//           if (dt != null && dt.isAfter(now)) return false;
//         }
//       } else if (f.availability == 'Within 15 days') {
//         if (avFrom != null && avFrom.isNotEmpty) {
//           final dt = DateTime.tryParse(avFrom);
//           if (dt != null && dt.isAfter(now.add(const Duration(days: 15))))
//             return false;
//         }
//       } else if (f.availability == 'Within 30 days') {
//         if (avFrom != null && avFrom.isNotEmpty) {
//           final dt = DateTime.tryParse(avFrom);
//           if (dt != null && dt.isAfter(now.add(const Duration(days: 30))))
//             return false;
//         }
//       }
//     }

//     // ── Preferred Tenant → DB field: preferredGuests ─────────────
// // Preferred Tenant → DB field: preferredGuests
// if (f.preferredTenant.isNotEmpty) {
//   final guests = parseJson(p['preferredGuests'])
//       .map((e) => e.toString().toLowerCase().trim())
//       .toList();

//   final q = f.preferredTenant.toLowerCase().trim();

//   if (q != 'anyone') {
//     final matchAnyone = guests.contains('anyone');

//     final matchDirect = guests.any((g) {
//       return g == q || g.contains(q) || q.contains(g);
//     });

//     if (!matchDirect && !matchAnyone) return false;
//   }
// }

//     // ── Parking → DB field: parking (string: 'Car' | 'Bike' | 'Both' | null) ──
// if (f.parking.isNotEmpty) {
//   final pkRaw = p['parking'];

//   final pkVal = pkRaw == null
//       ? ''
//       : pkRaw.toString().toLowerCase().trim();

//   final hasParking = pkVal == 'bike' ||
//                      pkVal == 'car'  ||
//                      pkVal == 'both';

//   final noParking = pkVal.isEmpty || pkVal == 'none';

//   if (f.parking.toLowerCase() == 'yes') {
//     if (!hasParking) return false;
//   }

//   if (f.parking.toLowerCase() == 'no') {
//     if (!noParking) return false;
//   }
// }

//     // ── Food Included → DB field: foodIncluded (boolean) ─────────────────────
// if (f.foodIncluded != null) {
//   final fiVal = p['foodIncluded'] == true;

//   if (f.foodIncluded == true && !fiVal) return false;
//   if (f.foodIncluded == false && fiVal) return false;
// }

// // ── Rent range → DB field: roomType[].rent ────────────────────────────────
// if (f.rentMin > 0 || f.rentMax > 0) {
//   final rooms = parseJson(p['roomType']);
//   if (rooms.isNotEmpty) {

//     final inRange = rooms.any((r) {
//       final rentRaw = (r as Map)['rent'];

//       double rent = 0;

//       if (rentRaw is num) {
//         rent = rentRaw.toDouble();
//       } else if (rentRaw != null) {
//         rent = double.tryParse(rentRaw.toString()) ?? 0;
//       }

//       if (rent <= 0) return true;

//       final minOk = f.rentMin <= 0 || rent >= f.rentMin;
//       final maxOk = f.rentMax <= 0 || rent <= f.rentMax;

//       return minOk && maxOk;
//     });

//     if (!inRange) return false;
//   }
// }
//     return true;
//   }).toList();
// }

// // ─── Screen ───────────────────────────────────────────────────────────────────

// class AllPropertiesScreen extends StatefulWidget {
//   final Map<String, String> queryParams;
//   const AllPropertiesScreen({super.key, this.queryParams = const {}});

//   @override
//   State<AllPropertiesScreen> createState() => _AllPropertiesScreenState();
// }

// class _AllPropertiesScreenState extends State<AllPropertiesScreen> {
//   // ── Data ──────────────────────────────────────────────────────────────────
//   List<dynamic> _properties = [];
//   bool _loading = true;
//   String? _error;

//   // ── Filters ───────────────────────────────────────────────────────────────
//   late PgFilterModel _f;

//   // ── Quick-filter bar state (inline chips above list) ──────────────────────
//   // These are separate from PgFilterModel so they can be toggled without reopening FilterScreen
//   String _genderFilter   = ''; // '' | 'Boys' | 'Girls' | 'Anyone'
//   String _roomTypeFilter = ''; // matches DB roomType[].sharing value
//   double _priceMax       = 0;  // 0 = no limit

//   // ── Pagination ────────────────────────────────────────────────────────────
//   int _page = 1;

//   // ── Saved / UI ────────────────────────────────────────────────────────────
//   final Map<String, bool> _saved = {};
//   final ScrollController _scrollCtrl = ScrollController();

//   // ── Sort ──────────────────────────────────────────────────────────────────
//   String _sortBy = 'newest';

//   // ─────────────────────────────────────────────────────────────────────────

//   @override
//   void initState() {
//     super.initState();
//     _f = PgFilterModel.fromQueryParams(widget.queryParams);
//     _fetchProperties();
//   }

//   @override
//   void dispose() {
//     _scrollCtrl.dispose();
//     super.dispose();
//   }

// @override
// void didChangeDependencies() {
//   super.didChangeDependencies();

//   final args = ModalRoute.of(context)?.settings.arguments;

//   if (args != null && args is Map<String, String>) {
//     _f = PgFilterModel.fromQueryParams(args);
//   }
// }

//   // ── Network ───────────────────────────────────────────────────────────────

//   Future<String?> _getToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('token');
//   }

//   Future<void> _fetchProperties() async {
//     setState(() { _loading = true; _error = null; });
//     try {
//       final token = await _getToken();
//       final res   = await http.get(
//         Uri.parse('$baseUrl/property/all'),
//         headers: {if (token != null) 'Authorization': 'Bearer $token'},
//       );
//       final ct = res.headers['content-type'] ?? '';
//       if (!ct.contains('application/json'))
//         throw Exception('Server error (${res.statusCode})');
//       if (res.statusCode != 200)
//         throw Exception(
//             (jsonDecode(res.body) as Map)['message'] ?? 'Error ${res.statusCode}');

//       final all = jsonDecode(res.body) as List<dynamic>;
//       setState(() {
//         _properties = all.where((p) {
//           final m  = p as Map;
//           if (m['id'] == null) return false;
//           final t  = (m['propertyType']  ?? '').toString().toLowerCase();
//           final t2 = (m['propertyType2'] ?? '').toString().toLowerCase();
//           final c  = (m['category']      ?? '').toString().toLowerCase();
//           return t == 'pg' || t2 == 'pg' || c == 'pg' ||
//               t.contains('pg') || c.contains('pg') || t.contains('hostel');
//         }).toList();
//       });
//     } catch (e) {
//       setState(() => _error = e.toString());
//     } finally {
//       setState(() => _loading = false);
//     }
//   }

//   // ── Filtered + sorted list ────────────────────────────────────────────────

//   List<dynamic> get _filtered {
//     // 1. Apply PgFilterModel (from LocationScreen / FilterScreen)
//     List<dynamic> list = applyFilters(_properties, _f);

//     // 2. Apply quick-filter bar chips ─────────────────────────────────────────

//     // Gender quick filter → DB preferredTenant
//     if (_genderFilter.isNotEmpty) {
//       list = list.where((p) {
//         final label = _genderLabel(p as Map);
//         if (_genderFilter == 'Anyone') return true;
//         return label == _genderFilter || label == 'Anyone';
//       }).toList();
//     }

//     // Room type quick filter → DB roomType[].sharing
//     if (_roomTypeFilter.isNotEmpty) {
//       list = list.where((p) {
//         final rooms = parseJson((p as Map)['roomType']);
//         return rooms.any((r) {
//           final sharing = (r as Map)['sharing']?.toString().toLowerCase().trim() ?? '';
//           final q       = _roomTypeFilter.toLowerCase().trim();
//           return sharing.contains(q) || q.contains(sharing);
//         });
//       }).toList();
//     }

//     // Price max quick filter → DB roomType[].rent
//     if (_priceMax > 0) {
//       list = list.where((p) {
//         final rooms = parseJson((p as Map)['roomType']);
//         if (rooms.isEmpty) return true;
//         return rooms.any((r) {
//           final rent = double.tryParse(
//                   (r as Map)['rent']?.toString() ?? '') ?? 0;
//           return rent <= _priceMax;
//         });
//       }).toList();
//     }

//     // 3. Sort ─────────────────────────────────────────────────────────────────
//     list = List.from(list);
//     list.sort((a, b) {
//       if (_sortBy == 'price-low' || _sortBy == 'price-high') {
//         double price(dynamic p) {
//           final rooms = parseJson((p as Map)['roomType']);
//           if (rooms.isNotEmpty)
//             return double.tryParse(
//                     (rooms[0] as Map)['rent']?.toString() ?? '') ?? 0;
//           return 0;
//         }
//         return _sortBy == 'price-low'
//             ? price(a).compareTo(price(b))
//             : price(b).compareTo(price(a));
//       }
//       if (_sortBy == 'newest' || _sortBy == 'oldest') {
//         final da = DateTime.tryParse(
//                 (a as Map)['createdAt']?.toString() ?? '') ?? DateTime(2000);
//         final db = DateTime.tryParse(
//                 (b as Map)['createdAt']?.toString() ?? '') ?? DateTime(2000);
//         return _sortBy == 'newest' ? db.compareTo(da) : da.compareTo(db);
//       }
//       return 0;
//     });

//     return list;
//   }

//   int get _totalPages =>
//       (_filtered.length / kItemsPerPage).ceil().clamp(1, 99999);

//   List<dynamic> get _paginated {
//     final f     = _filtered;
//     final start = (_page - 1) * kItemsPerPage;
//     final end   = (start + kItemsPerPage).clamp(0, f.length);
//     return start < f.length ? f.sublist(start, end) : [];
//   }

//   void _scrollTop() {
//     if (_scrollCtrl.hasClients)
//       _scrollCtrl.animateTo(0,
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeOut);
//   }

//   // ── Open FilterScreen ─────────────────────────────────────────────────────

//   void _openFilters() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         fullscreenDialog: true,
//         builder: (_) => FilterScreen(
//           initial:       _f,
//           allProperties: _properties,
//           onApply: (updated) => setState(() {
//             _f    = updated;
//             _page = 1;
//           }),
//         ),
//       ),
//     );
//   }

//   // ── Sort bottom sheet ─────────────────────────────────────────────────────

//   void _openSortSheet() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) {
//         const opts = {
//           'newest':     'Newest First',
//           'oldest':     'Oldest First',
//           'price-low':  'Price: Low → High',
//           'price-high': 'Price: High → Low',
//         };
//         return Padding(
//           padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text('Sort By',
//                   style: TextStyle(
//                       fontSize: 16, fontWeight: FontWeight.w700, color: kText)),
//               const SizedBox(height: 12),
//               ...opts.entries.map((e) => ListTile(
//                 contentPadding: EdgeInsets.zero,
//                 leading: Radio<String>(
//                   value:      e.key,
//                   groupValue: _sortBy,
//                   activeColor: kDark,
//                   onChanged: (v) {
//                     setState(() { _sortBy = v!; _page = 1; });
//                     Navigator.pop(context);
//                   },
//                 ),
//                 title: Text(e.value,
//                     style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: _sortBy == e.key
//                             ? FontWeight.w700 : FontWeight.w500,
//                         color: kText)),
//               )),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   // ── Quick-filter dropdown sheets ───────────────────────────────────────────

//   void _openGenderDropdown() {
//     // DB values for preferredTenant
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => _dropdownSheet(
//         'Gender (Preferred Tenant)',
//         ['Any', 'Boys', 'Girls', 'Anyone'],
//         (v) => setState(() {
//           _genderFilter = v == 'Any' ? '' : v;
//           _page         = 1;
//         }),
//       ),
//     );
//   }

//   void _openRoomTypeDropdown() {
//     // Must match DB roomType[].sharing values exactly
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => _dropdownSheet(
//         'Room Type',
//         [
//           'Any',
//           'Single room',
//           'Double sharing',
//           '3 Sharing',
//           '4+ Sharing',
//         ],
//         (v) => setState(() {
//           _roomTypeFilter = v == 'Any' ? '' : v;
//           _page           = 1;
//         }),
//       ),
//     );
//   }

//   void _openPriceDropdown() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => _dropdownSheet(
//         'Max Rent',
//         ['Any', '₹5,000', '₹8,000', '₹12,000', '₹20,000', '₹30,000+'],
//         (v) {
//           double max = 0;
//           if (v == '₹5,000')  max = 5000;
//           if (v == '₹8,000')  max = 8000;
//           if (v == '₹12,000') max = 12000;
//           if (v == '₹20,000') max = 20000;
//           if (v == '₹30,000+') max = 30000;
//           setState(() { _priceMax = max; _page = 1; });
//         },
//       ),
//     );
//   }

//   Widget _dropdownSheet(
//     String title,
//     List<String> opts,
//     void Function(String) onPick,
//   ) {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(title,
//               style: const TextStyle(
//                   fontSize: 16, fontWeight: FontWeight.w700, color: kText)),
//           const SizedBox(height: 12),
//           ...opts.map((o) => ListTile(
//             contentPadding: EdgeInsets.zero,
//             title: Text(o, style: const TextStyle(fontSize: 14, color: kText)),
//             onTap: () { onPick(o); Navigator.pop(context); },
//           )),
//         ],
//       ),
//     );
//   }

//   // ══════════════════════════════════ BUILD ═════════════════════════════════

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: kBg,
//       appBar:          _buildAppBar(),
//       body: Column(
//         children: [
//           _buildFilterBar(),
//           Expanded(
//             child: _loading
//                 ? _buildSkeleton()
//                 : _error != null
//                     ? _buildError()
//                     : _buildList(),
//           ),
//         ],
//       ),
//       bottomNavigationBar: _buildBottomBar(),
//     );
//   }

//   // ── AppBar ────────────────────────────────────────────────────────────────

//   PreferredSizeWidget _buildAppBar() => AppBar(
//     backgroundColor: Colors.white,
//     elevation:       0,
//     centerTitle:     true,
//     leading: IconButton(
//       icon: const Icon(Icons.arrow_back_ios_new_rounded,
//           size: 18, color: kText),
//       onPressed: () => Navigator.pop(context),
//     ),
//     title: const Text(
//       'RENT',
//       style: TextStyle(
//           fontSize: 16, fontWeight: FontWeight.w800,
//           color: kText, letterSpacing: 1.5),
//     ),
//     actions: [
//       IconButton(
//         icon: const Icon(Icons.chat_bubble_outline_rounded,
//             size: 22, color: kText),
//         onPressed: () {},
//       ),
//       IconButton(
//         icon: const Icon(Icons.favorite_border_rounded, size: 22, color: kText),
//         onPressed: () {},
//       ),
//     ],
//     bottom: PreferredSize(
//       preferredSize: const Size.fromHeight(1),
//       child: Container(height: 1, color: kBorder),
//     ),
//   );

//   // ── Filter Bar ────────────────────────────────────────────────────────────

//   Widget _buildFilterBar() => Container(
//     color: Colors.white,
//     padding: const EdgeInsets.symmetric(vertical: 10),
//     child: SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       padding: const EdgeInsets.symmetric(horizontal: 14),
//       child: Row(
//         children: [
//           _filterIconPill(),
//           const SizedBox(width: 8),
//           _localityPill(),
//           const SizedBox(width: 8),
//           _dropdownPill(
//             label:  _genderFilter.isEmpty ? 'Gender' : _genderFilter,
//             active: _genderFilter.isNotEmpty,
//             onTap:  _openGenderDropdown,
//           ),
//           const SizedBox(width: 8),
//           _dropdownPill(
//             label:  _roomTypeFilter.isEmpty ? 'Room Type' : _roomTypeFilter,
//             active: _roomTypeFilter.isNotEmpty,
//             onTap:  _openRoomTypeDropdown,
//           ),
//           const SizedBox(width: 8),
//           _dropdownPill(
//             label:  _priceMax > 0
//                 ? '≤ ₹${formatIndianFull(_priceMax.toInt())}'
//                 : 'Price',
//             active: _priceMax > 0,
//             onTap:  _openPriceDropdown,
//           ),
//         ],
//       ),
//     ),
//   );

//   Widget _filterIconPill() => GestureDetector(
//     onTap: _openFilters,
//     child: Container(
//       width: 44,
//       height: 40,
//       decoration: BoxDecoration(
//         color: kDark,
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: const Center(
//         child: Icon(Icons.tune_rounded, size: 18, color: Colors.white),
//       ),
//     ),
//   );

//   Widget _localityPill() {
//     final locality = _f.locality.isNotEmpty
//         ? _f.locality
//         : _f.city.isNotEmpty
//             ? _f.city
//             : 'All PGs';
//     final isActive = _f.locality.isNotEmpty || _f.city.isNotEmpty;

//     return GestureDetector(
//       onTap: () {
//         setState(() {
//           _f    = _f.copyWith(city: '', locality: '');
//           _page = 1;
//         });
//       },
//       child: Container(
//         height: 40,
//         padding: const EdgeInsets.symmetric(horizontal: 14),
//         decoration: BoxDecoration(
//           color: isActive ? kDark : Colors.white,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: isActive ? kDark : const Color(0xFF3D3D3D),
//             width: 1.5,
//           ),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(Icons.location_on_outlined, size: 15,
//                 color: isActive ? Colors.white : kText2),
//             const SizedBox(width: 5),
//             Text(locality,
//                 style: TextStyle(
//                     fontSize: 14, fontWeight: FontWeight.w500,
//                     color: isActive ? Colors.white : kText2)),
//             if (isActive) ...[
//               const SizedBox(width: 6),
//               Icon(Icons.close_rounded, size: 14,
//                   color: Colors.white.withOpacity(0.8)),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _dropdownPill({
//     required String label,
//     required bool active,
//     required VoidCallback onTap,
//   }) =>
//       GestureDetector(
//         onTap: onTap,
//         child: Container(
//           height: 40,
//           padding: const EdgeInsets.symmetric(horizontal: 14),
//           decoration: BoxDecoration(
//             color: active ? kDark : Colors.white,
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(
//               color: active ? kDark : const Color(0xFF3D3D3D),
//               width: 1.5,
//             ),
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Text(label,
//                   style: TextStyle(
//                       fontSize: 14, fontWeight: FontWeight.w500,
//                       color: active ? Colors.white : kText2)),
//               const SizedBox(width: 4),
//               Icon(Icons.keyboard_arrow_down_rounded, size: 18,
//                   color: active ? Colors.white : kText3),
//             ],
//           ),
//         ),
//       );

//   // ── List ──────────────────────────────────────────────────────────────────

//   Widget _buildList() {
//     final filtered  = _filtered;
//     final paginated = _paginated;

//     if (filtered.isEmpty) return _buildEmpty();

//     return ListView.builder(
//       controller: _scrollCtrl,
//       padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
//       itemCount: paginated.length + (_totalPages > 1 ? 1 : 0),
//       itemBuilder: (ctx, i) {
//         if (i == paginated.length) return _buildPagination();
//         return _buildCard(paginated[i] as Map<String, dynamic>);
//       },
//     );
//   }

//   // ── Property Card ─────────────────────────────────────────────────────────

//   Widget _buildCard(Map<String, dynamic> p) {
//     final isSaved = _saved[p['id']?.toString()] ?? false;
//     final images  = (p['images'] as List<dynamic>? ?? []);
//     final rooms   = parseJson(p['roomType']);

//     final ownerName = p['ownerName']?.toString() ??
//         p['contactName']?.toString() ?? '';
//     final updatedAt = timeAgo(
//         p['updatedAt']?.toString() ?? p['createdAt']?.toString());

//     final hasWifi = _hasAmenity(p, 'wifi');
//     final hasLift = _hasAmenity(p, 'lift') || _hasAmenity(p, 'elevator');
//     final hasAC   = rooms.isNotEmpty &&
//         parseJson((rooms[0] as Map)['amenities'])
//             .join(' ').toLowerCase().contains('ac');

//     final amenityList = <String>[
//       if (hasWifi) 'WiFi',
//       if (hasLift) 'Lift',
//       if (hasAC)   'AC',
//     ];

//     final double rating =
//         double.tryParse(p['rating']?.toString() ?? '') ?? 4.0;
//     final int reviewCount =
//         int.tryParse(p['reviewCount']?.toString() ?? '') ?? 0;

//     String? pricePerBed;
//     if (rooms.isNotEmpty) {
//       final rent = double.tryParse(
//               (rooms[0] as Map)['rent']?.toString() ?? '') ?? 0;
//       if (rent > 0) pricePerBed = '₹${formatIndianFull(rent.toInt())}';
//     }

//     return InkWell(
//       borderRadius: BorderRadius.circular(16),
//       onTap: () {
//         final rawId = p['id'] ?? p['propertyId'];
//         if (rawId == null) return;
//         final id = int.tryParse(rawId.toString());
//         if (id == null || id <= 0) return;
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => PropertyDetailScreen(propertyId: id),
//           ),
//         );
//       },
//       child: Container(
//         margin: const EdgeInsets.only(bottom: 16),
//         decoration: BoxDecoration(
//           color: kCard,
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.07),
//               blurRadius: 12,
//               offset: const Offset(0, 3),
//             ),
//           ],
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             _cardImage(p, images, isSaved),
//             Padding(
//               padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Title + Rating
//                   Row(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Expanded(
//                         child: Text(_getTitle(p),
//                             style: const TextStyle(
//                                 fontSize: 16, fontWeight: FontWeight.w800,
//                                 color: kText, height: 1.2)),
//                       ),
//                       const SizedBox(width: 8),
//                       if (reviewCount > 0)
//                         Text('${rating.toStringAsFixed(1)} ($reviewCount)',
//                             style: const TextStyle(
//                                 fontSize: 13, fontWeight: FontWeight.w600,
//                                 color: kText2)),
//                     ],
//                   ),
//                   const SizedBox(height: 4),

//                   // Location
//                   Row(
//                     children: [
//                       const Icon(Icons.location_on_outlined,
//                           size: 13, color: kText3),
//                       const SizedBox(width: 3),
//                       Expanded(
//                         child: Text(_getAddress(p),
//                             style: const TextStyle(fontSize: 12, color: kText3),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 6),

//                   // Gender badge
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 8, vertical: 3),
//                     decoration: BoxDecoration(
//                       color: const Color(0xFFF3F4F6),
//                       borderRadius: BorderRadius.circular(6),
//                     ),
//                     child: Text(
//                       '${_genderLabel(p)} PG',
//                       style: const TextStyle(
//                           fontSize: 11, fontWeight: FontWeight.w600,
//                           color: kText2),
//                     ),
//                   ),
//                   const SizedBox(height: 6),

//                   // Amenities
//                   if (amenityList.isNotEmpty)
//                     Row(
//                       children: [
//                         ...amenityList.take(3).expand((a) => [
//                           Text(a,
//                               style: const TextStyle(
//                                   fontSize: 12, color: kText2,
//                                   fontWeight: FontWeight.w500)),
//                           const Padding(
//                             padding: EdgeInsets.symmetric(horizontal: 5),
//                             child: Text('·',
//                                 style: TextStyle(fontSize: 12, color: kText3)),
//                           ),
//                         ]).toList()
//                           ..removeLast(),
//                       ],
//                     ),

//                   // Price per bed
//                   if (pricePerBed != null) ...[
//                     const SizedBox(height: 6),
//                     RichText(
//                       text: TextSpan(
//                         children: [
//                           TextSpan(
//                             text: pricePerBed,
//                             style: const TextStyle(
//                                 fontSize: 22, fontWeight: FontWeight.w900,
//                                 color: kText),
//                           ),
//                           const TextSpan(
//                             text: ' / bed',
//                             style: TextStyle(
//                                 fontSize: 13, fontWeight: FontWeight.w400,
//                                 color: kText3),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],

//                   const SizedBox(height: 10),
//                   if (rooms.isNotEmpty) _roomTypePills(rooms),
//                   const SizedBox(height: 14),
//                   Container(height: 1, color: kBorder),
//                   const SizedBox(height: 12),
//                   _ownerRow(p, ownerName, updatedAt),
//                   const SizedBox(height: 14),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ── Card image ─────────────────────────────────────────────────────────────

//   Widget _cardImage(
//     Map<String, dynamic> p,
//     List<dynamic> images,
//     bool isSaved,
//   ) {
//     final photoCount = images.length;
//     return Stack(
//       children: [
//         ClipRRect(
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
//           child: images.isNotEmpty
//               ? Image.network(
//                   images[0].toString(),
//                   height: 220,
//                   width: double.infinity,
//                   fit: BoxFit.cover,
//                   errorBuilder: (_, __, ___) => _noImg(),
//                 )
//               : _noImg(),
//         ),
//         Positioned(
//           bottom: 10,
//           left: 12,
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//             decoration: BoxDecoration(
//               color: Colors.black54,
//               borderRadius: BorderRadius.circular(20),
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 const Icon(Icons.photo_camera_outlined,
//                     size: 12, color: Colors.white),
//                 const SizedBox(width: 4),
//                 Text(
//                   '1/${photoCount > 0 ? photoCount : 1}',
//                   style: const TextStyle(
//                       color: Colors.white, fontSize: 11,
//                       fontWeight: FontWeight.w600),
//                 ),
//               ],
//             ),
//           ),
//         ),
//         Positioned(
//           top: 10,
//           right: 10,
//           child: Column(
//             children: [
//               _circleIconBtn(
//                 isSaved ? Icons.favorite : Icons.favorite_border_rounded,
//                 color: isSaved ? kRed : kText,
//                 onTap: () => setState(
//                     () => _saved[p['id'].toString()] = !isSaved),
//               ),
//               const SizedBox(height: 8),
//               _circleIconBtn(Icons.share_outlined,
//                   color: kText, onTap: () {}),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _circleIconBtn(
//     IconData icon, {
//     required Color color,
//     required VoidCallback onTap,
//   }) =>
//       GestureDetector(
//         onTap: onTap,
//         child: Container(
//           width: 36, height: 36,
//           decoration: const BoxDecoration(
//             color: Colors.white,
//             shape: BoxShape.circle,
//             boxShadow: [
//               BoxShadow(color: Colors.black12, blurRadius: 6,
//                   offset: Offset(0, 2)),
//             ],
//           ),
//           child: Center(child: Icon(icon, size: 18, color: color)),
//         ),
//       );

//   // ── Room type pills ────────────────────────────────────────────────────────

//   Widget _roomTypePills(List<dynamic> rooms) {
//     final pills = rooms.take(3).map<Widget>((r) {
//       final room    = r as Map;
//       final sharing = room['sharing']?.toString() ?? 'Room';
//       final rent    = double.tryParse(room['rent']?.toString() ?? '') ?? 0;
//       final priceLabel =
//           rent > 0 ? '₹${formatIndian(rent.toInt())}' : 'N/A';

//       String shortLabel = sharing;
//       if (sharing.toLowerCase().contains('single'))  shortLabel = 'Private';
//       if (sharing.toLowerCase().contains('double'))  shortLabel = 'Double';
//       if (sharing.toLowerCase() == '3 sharing' ||
//           sharing.toLowerCase().contains('3 shar'))  shortLabel = 'Triple';
//       if (sharing.toLowerCase().contains('4+') ||
//           sharing.toLowerCase().contains('4 shar'))  shortLabel = '4+';

//       return Container(
//         margin: const EdgeInsets.only(right: 8),
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: kBorder, width: 1.5),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(shortLabel,
//                 style: const TextStyle(
//                     fontSize: 13, fontWeight: FontWeight.w500, color: kText2)),
//             Container(
//                 margin: const EdgeInsets.symmetric(horizontal: 8),
//                 width: 1, height: 14, color: kBorder),
//             Text(priceLabel,
//                 style: const TextStyle(
//                     fontSize: 13, fontWeight: FontWeight.w700, color: kText)),
//           ],
//         ),
//       );
//     }).toList();

//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       child: Row(children: pills),
//     );
//   }

//   // ── Owner row ──────────────────────────────────────────────────────────────

//   Widget _ownerRow(
//     Map<String, dynamic> p,
//     String ownerName,
//     String updatedAt,
//   ) {
//     final initials    = _initials(ownerName.isNotEmpty ? ownerName : null);
//     final avatarColor = _avatarColor(ownerName.isNotEmpty ? ownerName : null);
//     final displayName = ownerName.isNotEmpty ? ownerName : 'Property Owner';

//     return Row(
//       children: [
//         Container(
//           width: 40, height: 40,
//           decoration: BoxDecoration(
//             color: avatarColor, shape: BoxShape.circle),
//           child: Center(
//             child: Text(initials,
//                 style: const TextStyle(
//                     color: Colors.white, fontSize: 14,
//                     fontWeight: FontWeight.w700)),
//           ),
//         ),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(displayName,
//                   style: const TextStyle(
//                       fontSize: 13, fontWeight: FontWeight.w700, color: kText)),
//               if (updatedAt.isNotEmpty)
//                 Text('Updated $updatedAt',
//                     style: const TextStyle(fontSize: 11, color: kText3)),
//             ],
//           ),
//         ),
//         GestureDetector(
//           onTap: () {},
//           child: Container(
//             width: 40, height: 40,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(10),
//               border: Border.all(color: kBorder, width: 1.5),
//             ),
//             child: const Center(
//               child: Icon(Icons.chat_bubble_outline_rounded,
//                   size: 18, color: kText2),
//             ),
//           ),
//         ),
//         const SizedBox(width: 8),
//         GestureDetector(
//           onTap: () async {
//             final mobile = p['mobileNo']?.toString();
//             if (mobile != null && mobile.isNotEmpty) {
//               final uri = Uri.parse('tel:$mobile');
//               if (await canLaunchUrl(uri)) await launchUrl(uri);
//             }
//           },
//           child: Container(
//             height: 40,
//             padding: const EdgeInsets.symmetric(horizontal: 16),
//             decoration: BoxDecoration(
//               color: kDark,
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: const Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Icon(Icons.phone_outlined, size: 15, color: Colors.white),
//                 SizedBox(width: 6),
//                 Text('Contact',
//                     style: TextStyle(
//                         fontSize: 13, fontWeight: FontWeight.w700,
//                         color: Colors.white)),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   // ── Bottom bar ────────────────────────────────────────────────────────────

//   Widget _buildBottomBar() => Container(
//     decoration: const BoxDecoration(
//       color: Colors.white,
//       border: Border(top: BorderSide(color: kBorder)),
//       boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8,
//           offset: Offset(0, -2))],
//     ),
//     child: SafeArea(
//       top: false,
//       child: SizedBox(
//         height: 56,
//         child: Row(
//           children: [
//             Expanded(
//               child: GestureDetector(
//                 onTap: _openSortSheet,
//                 behavior: HitTestBehavior.opaque,
//                 child: const Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(Icons.swap_vert_rounded, size: 20, color: kText2),
//                     SizedBox(height: 2),
//                     Text('Sort',
//                         style: TextStyle(fontSize: 12,
//                             fontWeight: FontWeight.w600, color: kText2)),
//                   ],
//                 ),
//               ),
//             ),
//             Container(width: 1, height: 36, color: kBorder),
//             Expanded(
//               child: GestureDetector(
//                 onTap: () {},
//                 behavior: HitTestBehavior.opaque,
//                 child: const Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(Icons.workspace_premium_rounded,
//                         size: 20, color: kOrange),
//                     SizedBox(height: 2),
//                     Text('Premium Filters',
//                         style: TextStyle(fontSize: 12,
//                             fontWeight: FontWeight.w600, color: kOrange)),
//                   ],
//                 ),
//               ),
//             ),
//             Container(width: 1, height: 36, color: kBorder),
//             Expanded(
//               child: GestureDetector(
//                 onTap: _openFilters,
//                 behavior: HitTestBehavior.opaque,
//                 child: const Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(Icons.tune_rounded, size: 20, color: kText2),
//                     SizedBox(height: 2),
//                     Text('Filters',
//                         style: TextStyle(fontSize: 12,
//                             fontWeight: FontWeight.w600, color: kText2)),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     ),
//   );

//   // ── Pagination ────────────────────────────────────────────────────────────

//   Widget _buildPagination() {
//     final total = _totalPages;
//     List<int> pages;
//     if (total <= 5)
//       pages = List.generate(total, (i) => i + 1);
//     else if (_page <= 3)
//       pages = [1, 2, 3, 4, 5];
//     else if (_page >= total - 2)
//       pages = List.generate(5, (i) => total - 4 + i);
//     else
//       pages = [_page - 2, _page - 1, _page, _page + 1, _page + 2];

//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 20),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           _pBtn('<', _page > 1, () { setState(() => _page--); _scrollTop(); }),
//           ...pages.map((n) => _pBtn(n.toString(), true, () {
//             setState(() => _page = n); _scrollTop();
//           }, active: _page == n)),
//           _pBtn('>', _page < total,
//               () { setState(() => _page++); _scrollTop(); }),
//         ],
//       ),
//     );
//   }

//   Widget _pBtn(
//     String label,
//     bool enabled,
//     VoidCallback onTap, {
//     bool active = false,
//   }) =>
//       GestureDetector(
//         onTap: enabled ? onTap : null,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 150),
//           margin: const EdgeInsets.symmetric(horizontal: 3),
//           width: 36, height: 36,
//           decoration: BoxDecoration(
//             color: active ? kDark : Colors.white,
//             border: Border.all(
//                 color: active ? kDark : kBorder, width: 1.5),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Center(
//             child: Text(label,
//                 style: TextStyle(
//                     fontSize: 13, fontWeight: FontWeight.w600,
//                     color: active ? Colors.white
//                         : enabled ? kText2 : kText3)),
//           ),
//         ),
//       );

//   // ── State widgets ──────────────────────────────────────────────────────────

//   Widget _noImg() => Container(
//     height: 220, width: double.infinity,
//     decoration: const BoxDecoration(
//       color: kGreenLight,
//       borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
//     ),
//     child: const Center(
//       child: Icon(Icons.apartment_outlined, size: 48, color: kGreenMid),
//     ),
//   );

//   Widget _buildSkeleton() => ListView.builder(
//     padding: const EdgeInsets.all(14),
//     itemCount: 3,
//     itemBuilder: (_, __) => Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: Colors.white, borderRadius: BorderRadius.circular(16)),
//       child: Column(
//         children: [
//           _shim(double.infinity, 220,
//               radius: const BorderRadius.vertical(top: Radius.circular(16))),
//           Padding(
//             padding: const EdgeInsets.all(14),
//             child: Column(children: [
//               _shim(double.infinity, 16),
//               const SizedBox(height: 8),
//               _shim(200, 12),
//               const SizedBox(height: 12),
//               _shim(double.infinity, 40),
//             ]),
//           ),
//         ],
//       ),
//     ),
//   );

//   Widget _shim(double w, double h, {BorderRadius? radius}) => Container(
//     width: w, height: h,
//     decoration: BoxDecoration(
//       color: const Color(0xFFEEEFF1),
//       borderRadius: radius ?? BorderRadius.circular(6),
//     ),
//   );

//   Widget _buildError() => Center(
//     child: Padding(
//       padding: const EdgeInsets.all(24),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           const Icon(Icons.wifi_off_rounded, size: 48, color: kText3),
//           const SizedBox(height: 12),
//           Text(_error!,
//               textAlign: TextAlign.center,
//               style: const TextStyle(color: kText2, fontSize: 13)),
//           const SizedBox(height: 16),
//           ElevatedButton(
//             onPressed: _fetchProperties,
//             style: ElevatedButton.styleFrom(
//               backgroundColor: kDark,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10)),
//               elevation: 0,
//             ),
//             child: const Text('Retry',
//                 style: TextStyle(color: Colors.white,
//                     fontWeight: FontWeight.bold)),
//           ),
//         ],
//       ),
//     ),
//   );

//   Widget _buildEmpty() => Center(
//     child: Padding(
//       padding: const EdgeInsets.all(40),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             width: 80, height: 80,
//             decoration: const BoxDecoration(
//                 color: kGreenLight, shape: BoxShape.circle),
//             child: const Center(
//               child: Icon(Icons.apartment_outlined, size: 40, color: kGreen),
//             ),
//           ),
//           const SizedBox(height: 16),
//           const Text('No PGs found',
//               style: TextStyle(
//                   fontSize: 18, fontWeight: FontWeight.bold, color: kText)),
//           const SizedBox(height: 6),
//           const Text('Try adjusting your filters',
//               style: TextStyle(fontSize: 13, color: kText3)),
//           const SizedBox(height: 20),
//           ElevatedButton(
//             onPressed: () => setState(() {
//               _f              = _f.resetFilters();
//               _genderFilter   = '';
//               _roomTypeFilter = '';
//               _priceMax       = 0;
//               _page           = 1;
//             }),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: kDark,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10)),
//               elevation: 0,
//               padding: const EdgeInsets.symmetric(
//                   horizontal: 24, vertical: 12),
//             ),
//             child: const Text('Clear Filters',
//                 style: TextStyle(color: Colors.white,
//                     fontWeight: FontWeight.bold)),
//           ),
//         ],
//       ),
//     ),
//   );
// }



// // ViewAllpropertys.dart
// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:rentit/Locations/LocationScreen.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:rentit/main/PropertyDetails.dart';

// import 'filter_model.dart';
// import 'filter_screen.dart';         // Standard filter screen
// import 'premium_filter_screen.dart'; // Premium filter screen

// // ── Constants ─────────────────────────────────────────────────────────────────
// const String baseUrl       = 'http://10.119.213.103:5000';
// const int    kItemsPerPage = 8;

// // ── Palette ───────────────────────────────────────────────────────────────────
// const Color kDark       = Color(0xFF1A2B40);
// const Color kGreen      = Color(0xFF0A7C66);
// const Color kGreenLight = Color(0xFFF0FAF4);
// const Color kGreenMid   = Color(0xFFD1FAE5);
// const Color kText       = Color(0xFF111827);
// const Color kText2      = Color(0xFF4B5563);
// const Color kText3      = Color(0xFF9CA3AF);
// const Color kBorder     = Color(0xFFE5E7EB);
// const Color kBg         = Color(0xFFF5F6F8);
// const Color kCard       = Colors.white;
// const Color kRed        = Color(0xFFEF4444);
// const Color kBlue       = Color(0xFF3B82F6);
// const Color kOrange     = Color(0xFFF59E0B);

// // ── JSON / formatting helpers ─────────────────────────────────────────────────

// List<dynamic> parseJson(dynamic val) {
//   if (val == null) return [];
//   if (val is bool) return [];
//   if (val is List) return val;
//   if (val is Map) return val.values.toList();
//   try {
//     final p = jsonDecode(val.toString());
//     return p is List ? p : [];
//   } catch (_) {
//     return [];
//   }
// }

// String? jsonText(dynamic val) {
//   if (val == null) return null;
//   if (val is String) return val;
//   final arr = parseJson(val);
//   return arr.isNotEmpty ? arr.join(', ') : null;
// }

// String formatIndian(int n) {
//   if (n <= 0) return '0';
//   if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}k';
//   return n.toString();
// }

// String formatIndianFull(int n) {
//   if (n <= 0) return '0';
//   final s = n.toString();
//   if (s.length <= 3) return s;
//   final last3 = s.substring(s.length - 3);
//   String rest   = s.substring(0, s.length - 3);
//   String result = '';
//   int count = 0;
//   for (int i = rest.length - 1; i >= 0; i--) {
//     result = rest[i] + result;
//     count++;
//     if (count == 2 && i != 0) {
//       result = ',$result';
//       count = 0;
//     }
//   }
//   return '$result,$last3';
// }

// String timeAgo(String? d) {
//   if (d == null) return '';
//   try {
//     final diff = DateTime.now().difference(DateTime.parse(d));
//     final days = diff.inDays;
//     if (days == 0) return 'Today';
//     if (days == 1) return '1 day ago';
//     if (days < 7) return '$days days ago';
//     if (days < 30) {
//       final w = (days / 7).floor();
//       return '$w week${w > 1 ? 's' : ''} ago';
//     }
//     final m = (days / 30).floor();
//     return '$m month${m > 1 ? 's' : ''} ago';
//   } catch (_) {
//     return '';
//   }
// }

// // ── Amenity check ─────────────────────────────────────────────────────────────

// bool _hasAmenity(Map p, String kw) {
//   final key = kw.toLowerCase().replaceAll(' ', '');

//   final pgAm = p['pgAmenities'];
//   if (pgAm is Map) {
//     if (key == 'wifi' && pgAm['wifi'] == true) return true;
//     if (key == 'powerbackup' && pgAm['powerBackup'] == true) return true;
//     if (key == 'lift' && pgAm['lift'] == true) return true;
//     if (key == 'mess' && pgAm['mess'] == true) return true;
//     if (key == 'refrigerator' && pgAm['refrigerator'] == true) return true;
//     if (key == 'laundry' && pgAm['laundry'] == true) return true;
//     if (key == 'roomcleaning' && pgAm['roomCleaning'] == true) return true;
//     if (key == 'commontv' && pgAm['commonTV'] == true) return true;
//   }

//   final rooms = parseJson(p['roomType']);
//   for (final r in rooms) {
//     final ams = parseJson((r as Map)['amenities'])
//         .join(' ')
//         .toLowerCase()
//         .replaceAll(' ', '');
//     if (ams.contains(key)) return true;
//   }

//   final joined = [
//     ...parseJson(p['societyAmenities']),
//     ...parseJson(p['amenities']),
//   ].join(' ').toLowerCase().replaceAll(' ', '');

//   return joined.contains(key);
// }

// // ── Price helpers ─────────────────────────────────────────────────────────────

// String? _getPrice(Map p) {
//   final rooms = parseJson(p['roomType']);
//   if (rooms.isNotEmpty) {
//     final rent =
//         double.tryParse((rooms[0] as Map)['rent']?.toString() ?? '');
//     if (rent != null && rent > 0) return '₹${formatIndian(rent.toInt())}';
//   }
//   final rent = double.tryParse(
//       (p['rent'] ?? p['expectedRent'])?.toString() ?? '');
//   if (rent != null && rent > 0) return '₹${formatIndian(rent.toInt())}';
//   return null;
// }

// String _getTitle(Map p) =>
//     p['propertyName']?.toString().trim().isNotEmpty == true
//         ? p['propertyName'].toString().trim()
//         : 'PG Accommodation';

// String _getAddress(Map p) {
//   final parts = [p['locality'], p['city']]
//       .where((e) => e != null && e.toString().trim().isNotEmpty)
//       .map((e) => e.toString().trim())
//       .toList();
//   return parts.isNotEmpty
//       ? parts.join(', ')
//       : (p['street']?.toString() ?? '');
// }

// String _genderLabel(Map p) {
//   final tenants = parseJson(p['preferredTenant'])
//       .map((e) => e.toString().toLowerCase().trim())
//       .toList();
//   if (tenants.contains('boys') || tenants.contains('male')) return 'Boys';
//   if (tenants.contains('girls') || tenants.contains('female')) return 'Girls';
//   return 'Anyone';
// }

// String _initials(String? name) {
//   if (name == null || name.trim().isEmpty) return 'PG';
//   final parts = name.trim().split(' ');
//   if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
//   return parts[0]
//       .substring(0, parts[0].length >= 2 ? 2 : 1)
//       .toUpperCase();
// }

// Color _avatarColor(String? name) {
//   final colors = [
//     const Color(0xFFE91E63), const Color(0xFF9C27B0),
//     const Color(0xFF3F51B5), const Color(0xFF2196F3),
//     const Color(0xFF009688), const Color(0xFF4CAF50),
//     const Color(0xFFFF5722), const Color(0xFF795548),
//   ];
//   if (name == null) return colors[0];
//   return colors[name.codeUnitAt(0) % colors.length];
// }

// // ── Master filter function ────────────────────────────────────────────────────

// List<dynamic> applyFilters(List<dynamic> properties, PgFilterModel f) {
//   List<dynamic> list = List.from(properties);

//   // ── City ──────────────────────────────────────────────────────────────────
//   if (f.city.isNotEmpty) {
//     list = list.where((p) {
//       final city = (p as Map)['city']?.toString().toLowerCase().trim() ?? '';
//       return city == f.city.toLowerCase().trim();
//     }).toList();
//   }

//   // ── Locality ──────────────────────────────────────────────────────────────
//   if (f.locality.isNotEmpty) {
//     final q = f.locality.toLowerCase();
//     list = list.where((p) {
//       final m = p as Map;
//       return (m['locality']?.toString().toLowerCase().contains(q) ?? false) ||
//           (m['street']?.toString().toLowerCase().contains(q) ?? false) ||
//           (m['landmark']?.toString().toLowerCase().contains(q) ?? false);
//     }).toList();
//   }

//   // ── Free-text search ──────────────────────────────────────────────────────
//   if (f.search.isNotEmpty) {
//     final q = f.search.toLowerCase();
//     list = list.where((p) {
//       final m = p as Map;
//       return (m['locality']?.toString().toLowerCase().contains(q) ?? false) ||
//           (m['street']?.toString().toLowerCase().contains(q) ?? false) ||
//           (m['landmark']?.toString().toLowerCase().contains(q) ?? false) ||
//           (m['propertyName']?.toString().toLowerCase().contains(q) ?? false) ||
//           (m['city']?.toString().toLowerCase().contains(q) ?? false);
//     }).toList();
//   }

//   // ── PG For → DB: preferredTenant ─────────────────────────────────────────
//   if (f.pgFor.isNotEmpty && f.pgFor != 'Anyone') {
//     final want = f.pgFor.toLowerCase().trim();
//     list = list.where((p) {
//       final tenants = parseJson((p as Map)['preferredTenant'])
//           .map((e) => e.toString().toLowerCase().trim())
//           .toList();
//       if (tenants.isEmpty) return true;
//       return tenants.contains(want) ||
//           tenants.contains('anyone') ||
//           tenants.contains('any');
//     }).toList();
//   }

//   // ── Room Type → DB: roomType[].sharing ────────────────────────────────────
//   if (f.sharingTypes.isNotEmpty) {
//     list = list.where((p) {
//       final rooms = parseJson((p as Map)['roomType']);
//       if (rooms.isEmpty) return false;
//       return rooms.any((r) {
//         final sharing =
//             (r as Map)['sharing']?.toString().toLowerCase().trim() ?? '';
//         return f.sharingTypes.any(
//           (s) =>
//               sharing.contains(s.toLowerCase().trim()) ||
//               s.toLowerCase().trim().contains(sharing),
//         );
//       });
//     }).toList();
//   }

//   // ── Preferred Tenant → DB: preferredGuests ────────────────────────────────
//   if (f.preferredTenant.isNotEmpty && f.preferredTenant != 'Anyone') {
//     final want = f.preferredTenant.toLowerCase().trim();
//     list = list.where((p) {
//       final guests = parseJson((p as Map)['preferredGuests'])
//           .map((e) => e.toString().toLowerCase().trim())
//           .toList();
//       if (guests.isEmpty) return true;
//       return guests.any(
//               (g) => g == want || g.contains(want) || want.contains(g)) ||
//           guests.contains('anyone') ||
//           guests.contains('any');
//     }).toList();
//   }

//   // ── Availability → DB: availableFrom ─────────────────────────────────────
//   if (f.availability.isNotEmpty) {
//     final now = DateTime.now();
//     list = list.where((p) {
//       final avFrom = (p as Map)['availableFrom']?.toString();
//       if (avFrom == null || avFrom.isEmpty) return true;
//       final dt = DateTime.tryParse(avFrom);
//       if (dt == null) return true;
//       if (f.availability == 'Immediately') return !dt.isAfter(now);
//       if (f.availability == 'Within 15 days')
//         return !dt.isAfter(now.add(const Duration(days: 15)));
//       if (f.availability == 'Within 30 days')
//         return !dt.isAfter(now.add(const Duration(days: 30)));
//       return true;
//     }).toList();
//   }

//   // ── Parking → DB: parking ────────────────────────────────────────────────
//   if (f.parking.isNotEmpty) {
//     list = list.where((p) {
//       final pkRaw = (p as Map)['parking'];
//       final pk =
//           pkRaw == null ? '' : pkRaw.toString().toLowerCase().trim();
//       final hasParking = pk == 'bike' || pk == 'car' || pk == 'both';
//       final noParking = pk.isEmpty || pk == 'none';
//       if (f.parking.toLowerCase() == 'yes') return hasParking;
//       if (f.parking.toLowerCase() == 'no') return noParking;
//       return true;
//     }).toList();
//   }

//   // ── Food Included → DB: foodIncluded (bool) ───────────────────────────────
//   if (f.foodIncluded != null) {
//     list = list.where((p) {
//       final fi = (p as Map)['foodIncluded'];
//       final included = fi == true || fi?.toString() == 'true';
//       return f.foodIncluded! ? included : !included;
//     }).toList();
//   }

//   // ── Rent range → DB: roomType[].rent ─────────────────────────────────────
//   if (f.rentMin > 0 || (f.rentMax > 0 && f.rentMax < 1000000)) {
//     list = list.where((p) {
//       final rooms = parseJson((p as Map)['roomType']);
//       if (rooms.isEmpty) return true;
//       return rooms.any((r) {
//         final rentRaw = (r as Map)['rent'];
//         double rent = 0;
//         if (rentRaw is num) {
//           rent = rentRaw.toDouble();
//         } else if (rentRaw != null) {
//           rent = double.tryParse(rentRaw.toString()) ?? 0;
//         }
//         if (rent <= 0) return true;
//         final minOk = f.rentMin <= 0 || rent >= f.rentMin;
//         final maxOk =
//             f.rentMax <= 0 || f.rentMax >= 1000000 || rent <= f.rentMax;
//         return minOk && maxOk;
//       });
//     }).toList();
//   }

//   // ── Premium: Amenities ────────────────────────────────────────────────────
//   if (f.amenities.isNotEmpty) {
//     list = list.where((p) {
//       return f.amenities.every((a) => _hasAmenity(p as Map, a));
//     }).toList();
//   }

//   // ── Premium: Restrictions / House Rules ──────────────────────────────────
//   if (f.restrictions.isNotEmpty) {
//     list = list.where((p) {
//       final prop  = p as Map;
//       final rules = parseJson(prop['houseRules'] ?? prop['restrictions']);
//       final rulesStr = rules.join(' ').toLowerCase();
//       return f.restrictions.every((r) =>
//           rulesStr.contains(r.toLowerCase().replaceAll('no ', '')));
//     }).toList();
//   }

//   return list;
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // AllPropertiesScreen
// // ─────────────────────────────────────────────────────────────────────────────

// class AllPropertiesScreen extends StatefulWidget {
//   final Map<String, String> queryParams;
//   const AllPropertiesScreen({super.key, this.queryParams = const {}});

//   @override
//   State<AllPropertiesScreen> createState() => _AllPropertiesScreenState();
// }

// class _AllPropertiesScreenState extends State<AllPropertiesScreen> {
//   // ── Data ──────────────────────────────────────────────────────────────────
//   List<dynamic> _properties = [];
//   bool _loading = true;
//   String? _error;

//   // ── Filters ───────────────────────────────────────────────────────────────
//   late PgFilterModel _f;

//   // ── Quick-filter bar state ────────────────────────────────────────────────
//   String _genderFilter   = '';
//   String _roomTypeFilter = '';
//   double _priceMax       = 0;

//   // ── Pagination ────────────────────────────────────────────────────────────
//   int _page = 1;

//   // ── Saved / UI ────────────────────────────────────────────────────────────
//   final Map<String, bool> _saved = {};
//   final ScrollController _scrollCtrl = ScrollController();

//   // ── Sort ──────────────────────────────────────────────────────────────────
//   String _sortBy = 'newest';

//   @override
//   void initState() {
//     super.initState();
//     _f = PgFilterModel.fromQueryParams(widget.queryParams);
//     _fetchProperties();
//   }

//   @override
//   void dispose() {
//     _scrollCtrl.dispose();
//     super.dispose();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     final args = ModalRoute.of(context)?.settings.arguments;
//     if (args != null && args is Map<String, String>) {
//       setState(() {
//         _f    = PgFilterModel.fromQueryParams(args);
//         _page = 1;
//       });
//     }
//   }

//   // ── Network ───────────────────────────────────────────────────────────────

//   Future<String?> _getToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('token');
//   }

// Future<void> _fetchProperties() async {
//   if (!mounted) return;

//   setState(() {
//     _loading = true;
//     _error = null;
//   });

//   try {
//     final token = await _getToken();

//     final res = await http.get(
//       Uri.parse('$baseUrl/property/all'),
//       headers: {if (token != null) 'Authorization': 'Bearer $token'},
//     );

//     if (!mounted) return; // 🔥 IMPORTANT

//     final ct = res.headers['content-type'] ?? '';
//     if (!ct.contains('application/json')) {
//       throw Exception('Server error (${res.statusCode})');
//     }

//     if (res.statusCode != 200) {
//       throw Exception(
//         (jsonDecode(res.body) as Map)['message'] ??
//             'Error ${res.statusCode}',
//       );
//     }

//     final all = jsonDecode(res.body) as List<dynamic>;

//     if (!mounted) return; // 🔥 IMPORTANT

//     setState(() {
//       _properties = all.where((p) {
//         final m = p as Map;
//         if (m['id'] == null) return false;
//         final t = (m['propertyType'] ?? '').toString().toLowerCase();
//         final t2 = (m['propertyType2'] ?? '').toString().toLowerCase();
//         final c = (m['category'] ?? '').toString().toLowerCase();
//         return t == 'pg' ||
//             t2 == 'pg' ||
//             c == 'pg' ||
//             t.contains('pg') ||
//             c.contains('pg') ||
//             t.contains('hostel');
//       }).toList();
//     });
//   } catch (e) {
//     if (!mounted) return; // 🔥 IMPORTANT
//     setState(() => _error = e.toString());
//   } finally {
//     if (!mounted) return; // 🔥 IMPORTANT
//     setState(() => _loading = false);
//   }
// }

//   // ── Computed list ─────────────────────────────────────────────────────────

//   List<dynamic> get _filtered {
//     // 1. Apply PgFilterModel (includes premium filters)
//     List<dynamic> list = applyFilters(_properties, _f);

//     // 2. Quick-filter bar
//     if (_genderFilter.isNotEmpty) {
//       list = list.where((p) {
//         final label = _genderLabel(p as Map);
//         if (_genderFilter == 'Anyone') return true;
//         return label == _genderFilter || label == 'Anyone';
//       }).toList();
//     }

//     if (_roomTypeFilter.isNotEmpty) {
//       list = list.where((p) {
//         final rooms = parseJson((p as Map)['roomType']);
//         return rooms.any((r) {
//           final sharing =
//               (r as Map)['sharing']?.toString().toLowerCase().trim() ?? '';
//           final q = _roomTypeFilter.toLowerCase().trim();
//           return sharing.contains(q) || q.contains(sharing);
//         });
//       }).toList();
//     }

//     if (_priceMax > 0) {
//       list = list.where((p) {
//         final rooms = parseJson((p as Map)['roomType']);
//         if (rooms.isEmpty) return true;
//         return rooms.any((r) {
//           final rent = double.tryParse(
//                   (r as Map)['rent']?.toString() ?? '') ?? 0;
//           return rent <= _priceMax;
//         });
//       }).toList();
//     }

//     // 3. Sort
//     list = List.from(list);
//     list.sort((a, b) {
//       if (_sortBy == 'price-low' || _sortBy == 'price-high') {
//         double price(dynamic p) {
//           final rooms = parseJson((p as Map)['roomType']);
//           if (rooms.isNotEmpty)
//             return double.tryParse(
//                     (rooms[0] as Map)['rent']?.toString() ?? '') ?? 0;
//           return 0;
//         }
//         return _sortBy == 'price-low'
//             ? price(a).compareTo(price(b))
//             : price(b).compareTo(price(a));
//       }
//       final da = DateTime.tryParse(
//               (a as Map)['createdAt']?.toString() ?? '') ?? DateTime(2000);
//       final db = DateTime.tryParse(
//               (b as Map)['createdAt']?.toString() ?? '') ?? DateTime(2000);
//       return _sortBy == 'newest' ? db.compareTo(da) : da.compareTo(db);
//     });

//     return list;
//   }

//   int get _totalPages =>
//       (_filtered.length / kItemsPerPage).ceil().clamp(1, 99999);

//   List<dynamic> get _paginated {
//     final f     = _filtered;
//     final start = (_page - 1) * kItemsPerPage;
//     final end   = (start + kItemsPerPage).clamp(0, f.length);
//     return start < f.length ? f.sublist(start, end) : [];
//   }

//   void _scrollTop() {
//     if (_scrollCtrl.hasClients)
//       _scrollCtrl.animateTo(0,
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeOut);
//   }

//   // ── Open standard filter (LocationScreen / FilterScreen) ──────────────────

//   void _openFilters() {
//     // If no city selected, push LocationScreen so user can pick city + locality
//     if (_f.city.isEmpty) {
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           fullscreenDialog: true,
//           builder: (_) => const LocationScreen(),
//         ),
//       );
//       return;
//     }

//     // Otherwise open the detailed FilterScreen
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         fullscreenDialog: true,
//         builder: (_) => FilterScreen(
//           initial: _f,
//           allProperties: _properties,
//           onApply: (updated) => setState(() {
//             _f    = updated;
//             _page = 1;
//           }),
//         ),
//       ),
//     );
//   }

//   // ── Open premium filter ───────────────────────────────────────────────────

//   void _openPremiumFilters() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         fullscreenDialog: true,
//         builder: (_) => PremiumFilterScreen(
//           initial: _f,
//           allProperties: _properties,
//           onApply: (updated) => setState(() {
//             _f    = updated;
//             _page = 1;
//           }),
//         ),
//       ),
//     );
//   }

//   // ── Sort bottom sheet ─────────────────────────────────────────────────────

//   void _openSortSheet() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) {
//         const opts = {
//           'newest':     'Newest First',
//           'oldest':     'Oldest First',
//           'price-low':  'Price: Low → High',
//           'price-high': 'Price: High → Low',
//         };
//         return Padding(
//           padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text('Sort By',
//                   style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w700,
//                       color: kText)),
//               const SizedBox(height: 12),
//               ...opts.entries.map((e) => ListTile(
//                     contentPadding: EdgeInsets.zero,
//                     leading: Radio<String>(
//                       value: e.key,
//                       groupValue: _sortBy,
//                       activeColor: kDark,
//                       onChanged: (v) {
//                         setState(() {
//                           _sortBy = v!;
//                           _page   = 1;
//                         });
//                         Navigator.pop(context);
//                       },
//                     ),
//                     title: Text(e.value,
//                         style: TextStyle(
//                             fontSize: 14,
//                             fontWeight: _sortBy == e.key
//                                 ? FontWeight.w700
//                                 : FontWeight.w500,
//                             color: kText)),
//                   )),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   // ── Quick-filter dropdown sheets ──────────────────────────────────────────

//   void _openGenderDropdown() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => _dropdownSheet(
//         'Gender (Preferred Tenant)',
//         ['Any', 'Boys', 'Girls', 'Anyone'],
//         (v) => setState(() {
//           _genderFilter = v == 'Any' ? '' : v;
//           _page         = 1;
//         }),
//       ),
//     );
//   }

//   void _openRoomTypeDropdown() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => _dropdownSheet(
//         'Room Type',
//         ['Any', 'Single room', 'Double sharing', '3 Sharing', '4+ Sharing'],
//         (v) => setState(() {
//           _roomTypeFilter = v == 'Any' ? '' : v;
//           _page           = 1;
//         }),
//       ),
//     );
//   }

//   void _openPriceDropdown() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => _dropdownSheet(
//         'Max Rent',
//         ['Any', '₹5,000', '₹8,000', '₹12,000', '₹20,000', '₹30,000+'],
//         (v) {
//           double max = 0;
//           if (v == '₹5,000') max = 5000;
//           if (v == '₹8,000') max = 8000;
//           if (v == '₹12,000') max = 12000;
//           if (v == '₹20,000') max = 20000;
//           if (v == '₹30,000+') max = 30000;
//           setState(() {
//             _priceMax = max;
//             _page     = 1;
//           });
//         },
//       ),
//     );
//   }

//   Widget _dropdownSheet(
//     String title,
//     List<String> opts,
//     void Function(String) onPick,
//   ) {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(title,
//               style: const TextStyle(
//                   fontSize: 16, fontWeight: FontWeight.w700, color: kText)),
//           const SizedBox(height: 12),
//           ...opts.map((o) => ListTile(
//                 contentPadding: EdgeInsets.zero,
//                 title: Text(o,
//                     style: const TextStyle(fontSize: 14, color: kText)),
//                 onTap: () {
//                   onPick(o);
//                   Navigator.pop(context);
//                 },
//               )),
//         ],
//       ),
//     );
//   }

//   // ══════════════════════════════════ BUILD ═════════════════════════════════

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: kBg,
//       appBar: _buildAppBar(),
//       body: Column(
//         children: [
//           _buildFilterBar(),
//           // Active premium filter indicator
//           if (_f.hasPremiumFilters) _buildPremiumBadge(),
//           Expanded(
//             child: _loading
//                 ? _buildSkeleton()
//                 : _error != null
//                     ? _buildError()
//                     : _buildList(),
//           ),
//         ],
//       ),
//       bottomNavigationBar: _buildBottomBar(),
//     );
//   }

//   // ── AppBar ────────────────────────────────────────────────────────────────

//   PreferredSizeWidget _buildAppBar() => AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios_new_rounded,
//               size: 18, color: kText),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Column(
//           children: [
//             const Text(
//               'RENT',
//               style: TextStyle(
//                   fontSize: 16,
//                   fontWeight: FontWeight.w800,
//                   color: kText,
//                   letterSpacing: 1.5),
//             ),
//             if (_filtered.isNotEmpty)
//               Text(
//                 '${_filtered.length} PG${_filtered.length == 1 ? '' : 's'} found',
//                 style: const TextStyle(
//                     fontSize: 11, color: kText3, fontWeight: FontWeight.w400),
//               ),
//           ],
//         ),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.chat_bubble_outline_rounded,
//                 size: 22, color: kText),
//             onPressed: () {},
//           ),
//           IconButton(
//             icon: const Icon(Icons.favorite_border_rounded,
//                 size: 22, color: kText),
//             onPressed: () {},
//           ),
//         ],
//         bottom: PreferredSize(
//           preferredSize: const Size.fromHeight(1),
//           child: Container(height: 1, color: kBorder),
//         ),
//       );

//   // ── Filter Bar ────────────────────────────────────────────────────────────

//   Widget _buildFilterBar() => Container(
//         color: Colors.white,
//         padding: const EdgeInsets.symmetric(vertical: 10),
//         child: SingleChildScrollView(
//           scrollDirection: Axis.horizontal,
//           padding: const EdgeInsets.symmetric(horizontal: 14),
//           child: Row(
//             children: [
//               _filterIconPill(),
//               const SizedBox(width: 8),
//               _localityPill(),
//               const SizedBox(width: 8),
//               _dropdownPill(
//                 label:  _genderFilter.isEmpty ? 'Gender' : _genderFilter,
//                 active: _genderFilter.isNotEmpty,
//                 onTap:  _openGenderDropdown,
//               ),
//               const SizedBox(width: 8),
//               _dropdownPill(
//                 label:  _roomTypeFilter.isEmpty ? 'Room Type' : _roomTypeFilter,
//                 active: _roomTypeFilter.isNotEmpty,
//                 onTap:  _openRoomTypeDropdown,
//               ),
//               const SizedBox(width: 8),
//               _dropdownPill(
//                 label:  _priceMax > 0
//                     ? '≤ ₹${formatIndianFull(_priceMax.toInt())}'
//                     : 'Price',
//                 active: _priceMax > 0,
//                 onTap:  _openPriceDropdown,
//               ),
//             ],
//           ),
//         ),
//       );

//   Widget _filterIconPill() => GestureDetector(
//         onTap: _openFilters,
//         child: Stack(
//           clipBehavior: Clip.none,
//           children: [
//             Container(
//               width: 44,
//               height: 40,
//               decoration: BoxDecoration(
//                 color: kDark,
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Center(
//                 child: Icon(Icons.tune_rounded, size: 18, color: Colors.white),
//               ),
//             ),
//             if (_f.activeCount > 0)
//               Positioned(
//                 top: -4,
//                 right: -4,
//                 child: Container(
//                   width: 18,
//                   height: 18,
//                   decoration: const BoxDecoration(
//                     color: kOrange,
//                     shape: BoxShape.circle,
//                   ),
//                   child: Center(
//                     child: Text(
//                       '${_f.activeCount}',
//                       style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 10,
//                           fontWeight: FontWeight.w800),
//                     ),
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       );

//   Widget _localityPill() {
//     final locality = _f.locality.isNotEmpty
//         ? _f.locality
//         : _f.city.isNotEmpty
//             ? _f.city
//             : 'All PGs';
//     final isActive = _f.locality.isNotEmpty || _f.city.isNotEmpty;

//     return GestureDetector(
//       onTap: () {
//         setState(() {
//           _f    = _f.copyWith(city: '', locality: '');
//           _page = 1;
//         });
//       },
//       child: Container(
//         height: 40,
//         padding: const EdgeInsets.symmetric(horizontal: 14),
//         decoration: BoxDecoration(
//           color: isActive ? kDark : Colors.white,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: isActive ? kDark : const Color(0xFF3D3D3D),
//             width: 1.5,
//           ),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(Icons.location_on_outlined,
//                 size: 15, color: isActive ? Colors.white : kText2),
//             const SizedBox(width: 5),
//             Text(locality,
//                 style: TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w500,
//                     color: isActive ? Colors.white : kText2)),
//             if (isActive) ...[
//               const SizedBox(width: 6),
//               Icon(Icons.close_rounded,
//                   size: 14, color: Colors.white.withOpacity(0.8)),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _dropdownPill({
//     required String label,
//     required bool active,
//     required VoidCallback onTap,
//   }) =>
//       GestureDetector(
//         onTap: onTap,
//         child: Container(
//           height: 40,
//           padding: const EdgeInsets.symmetric(horizontal: 14),
//           decoration: BoxDecoration(
//             color: active ? kDark : Colors.white,
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(
//               color: active ? kDark : const Color(0xFF3D3D3D),
//               width: 1.5,
//             ),
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Text(label,
//                   style: TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.w500,
//                       color: active ? Colors.white : kText2)),
//               const SizedBox(width: 4),
//               Icon(Icons.keyboard_arrow_down_rounded,
//                   size: 18,
//                   color: active ? Colors.white : kText3),
//             ],
//           ),
//         ),
//       );

//   // ── Premium badge strip ───────────────────────────────────────────────────

//   Widget _buildPremiumBadge() => GestureDetector(
//         onTap: _openPremiumFilters,
//         child: Container(
//           width: double.infinity,
//           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//           color: kOrange.withOpacity(0.08),
//           child: Row(
//             children: [
//               const Icon(Icons.workspace_premium_rounded,
//                   color: kOrange, size: 14),
//               const SizedBox(width: 6),
//               Text(
//                 '${_f.amenities.length + _f.nearby.length + _f.restrictions.length} premium filters active — tap to edit',
//                 style: const TextStyle(
//                     color: kOrange,
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600),
//               ),
//               const Spacer(),
//               GestureDetector(
//                 onTap: () => setState(() {
//                   _f = _f.copyWith(
//                     amenities: [],
//                     nearby: [],
//                     restrictions: [],
//                     premiumSort: '',
//                   );
//                   _page = 1;
//                 }),
//                 child: const Icon(Icons.close_rounded,
//                     color: kOrange, size: 16),
//               ),
//             ],
//           ),
//         ),
//       );

//   // ── List ──────────────────────────────────────────────────────────────────

//   Widget _buildList() {
//     final filtered  = _filtered;
//     final paginated = _paginated;

//     if (filtered.isEmpty) return _buildEmpty();

//     return ListView.builder(
//       controller: _scrollCtrl,
//       padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
//       itemCount: paginated.length + (_totalPages > 1 ? 1 : 0),
//       itemBuilder: (ctx, i) {
//         if (i == paginated.length) return _buildPagination();
//         return _buildCard(paginated[i] as Map<String, dynamic>);
//       },
//     );
//   }

//   // ── Property Card ─────────────────────────────────────────────────────────

//   Widget _buildCard(Map<String, dynamic> p) {
//     final isSaved = _saved[p['id']?.toString()] ?? false;
//     final images  = (p['images'] as List<dynamic>? ?? []);
//     final rooms   = parseJson(p['roomType']);

//     final ownerName = p['ownerName']?.toString() ??
//         p['contactName']?.toString() ?? '';
//     final updatedAt = timeAgo(
//         p['updatedAt']?.toString() ?? p['createdAt']?.toString());

//     final hasWifi = _hasAmenity(p, 'wifi');
//     final hasLift = _hasAmenity(p, 'lift') || _hasAmenity(p, 'elevator');
//     final hasAC   = rooms.isNotEmpty &&
//         parseJson((rooms[0] as Map)['amenities'])
//             .join(' ')
//             .toLowerCase()
//             .contains('ac');

//     final amenityList = <String>[
//       if (hasWifi) 'WiFi',
//       if (hasLift) 'Lift',
//       if (hasAC) 'AC',
//     ];

//     final double rating =
//         double.tryParse(p['rating']?.toString() ?? '') ?? 4.0;
//     final int reviewCount =
//         int.tryParse(p['reviewCount']?.toString() ?? '') ?? 0;

//     String? pricePerBed;
//     if (rooms.isNotEmpty) {
//       final rent = double.tryParse(
//               (rooms[0] as Map)['rent']?.toString() ?? '') ?? 0;
//       if (rent > 0) pricePerBed = '₹${formatIndianFull(rent.toInt())}';
//     }

//     return InkWell(
//       borderRadius: BorderRadius.circular(16),
//       onTap: () {
//         final rawId = p['id'] ?? p['propertyId'];
//         if (rawId == null) return;
//         final id = int.tryParse(rawId.toString());
//         if (id == null || id <= 0) return;
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => PropertyDetailScreen(propertyId: id),
//           ),
//         );
//       },
//       child: Container(
//         margin: const EdgeInsets.only(bottom: 16),
//         decoration: BoxDecoration(
//           color: kCard,
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.07),
//               blurRadius: 12,
//               offset: const Offset(0, 3),
//             ),
//           ],
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             _cardImage(p, images, isSaved),
//             Padding(
//               padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Title + Rating
//                   Row(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Expanded(
//                         child: Text(_getTitle(p),
//                             style: const TextStyle(
//                                 fontSize: 16,
//                                 fontWeight: FontWeight.w800,
//                                 color: kText,
//                                 height: 1.2)),
//                       ),
//                       const SizedBox(width: 8),
//                       if (reviewCount > 0)
//                         Row(
//                           children: [
//                             const Icon(Icons.star_rounded,
//                                 size: 14, color: kOrange),
//                             const SizedBox(width: 2),
//                             Text(
//                               '${rating.toStringAsFixed(1)} ($reviewCount)',
//                               style: const TextStyle(
//                                   fontSize: 12,
//                                   fontWeight: FontWeight.w600,
//                                   color: kText2),
//                             ),
//                           ],
//                         ),
//                     ],
//                   ),
//                   const SizedBox(height: 4),

//                   // Location
//                   Row(
//                     children: [
//                       const Icon(Icons.location_on_outlined,
//                           size: 13, color: kText3),
//                       const SizedBox(width: 3),
//                       Expanded(
//                         child: Text(_getAddress(p),
//                             style: const TextStyle(
//                                 fontSize: 12, color: kText3),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 6),

//                   // Gender badge
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 8, vertical: 3),
//                     decoration: BoxDecoration(
//                       color: const Color(0xFFF3F4F6),
//                       borderRadius: BorderRadius.circular(6),
//                     ),
//                     child: Text(
//                       '${_genderLabel(p)} PG',
//                       style: const TextStyle(
//                           fontSize: 11,
//                           fontWeight: FontWeight.w600,
//                           color: kText2),
//                     ),
//                   ),
//                   const SizedBox(height: 6),

//                   // Amenities
//                   if (amenityList.isNotEmpty)
//                     Row(
//                       children: [
//                         ...amenityList.take(3).expand((a) => [
//                               Text(a,
//                                   style: const TextStyle(
//                                       fontSize: 12,
//                                       color: kText2,
//                                       fontWeight: FontWeight.w500)),
//                               const Padding(
//                                 padding:
//                                     EdgeInsets.symmetric(horizontal: 5),
//                                 child: Text('·',
//                                     style: TextStyle(
//                                         fontSize: 12, color: kText3)),
//                               ),
//                             ]).toList()
//                           ..removeLast(),
//                       ],
//                     ),

//                   // Price per bed
//                   if (pricePerBed != null) ...[
//                     const SizedBox(height: 6),
//                     RichText(
//                       text: TextSpan(
//                         children: [
//                           TextSpan(
//                             text: pricePerBed,
//                             style: const TextStyle(
//                                 fontSize: 22,
//                                 fontWeight: FontWeight.w900,
//                                 color: kText),
//                           ),
//                           const TextSpan(
//                             text: ' / bed',
//                             style: TextStyle(
//                                 fontSize: 13,
//                                 fontWeight: FontWeight.w400,
//                                 color: kText3),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],

//                   const SizedBox(height: 10),
//                   if (rooms.isNotEmpty) _roomTypePills(rooms),
//                   const SizedBox(height: 14),
//                   Container(height: 1, color: kBorder),
//                   const SizedBox(height: 12),
//                   _ownerRow(p, ownerName, updatedAt),
//                   const SizedBox(height: 14),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ── Card image ─────────────────────────────────────────────────────────────

//   Widget _cardImage(
//     Map<String, dynamic> p,
//     List<dynamic> images,
//     bool isSaved,
//   ) {
//     final photoCount = images.length;
//     return Stack(
//       children: [
//         ClipRRect(
//           borderRadius:
//               const BorderRadius.vertical(top: Radius.circular(16)),
//           child: images.isNotEmpty
//               ? Image.network(
//                   images[0].toString(),
//                   height: 220,
//                   width: double.infinity,
//                   fit: BoxFit.cover,
//                   errorBuilder: (_, __, ___) => _noImg(),
//                 )
//               : _noImg(),
//         ),
//         Positioned(
//           bottom: 10,
//           left: 12,
//           child: Container(
//             padding:
//                 const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//             decoration: BoxDecoration(
//               color: Colors.black54,
//               borderRadius: BorderRadius.circular(20),
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 const Icon(Icons.photo_camera_outlined,
//                     size: 12, color: Colors.white),
//                 const SizedBox(width: 4),
//                 Text(
//                   '1/${photoCount > 0 ? photoCount : 1}',
//                   style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 11,
//                       fontWeight: FontWeight.w600),
//                 ),
//               ],
//             ),
//           ),
//         ),
//         Positioned(
//           top: 10,
//           right: 10,
//           child: Column(
//             children: [
//               _circleIconBtn(
//                 isSaved
//                     ? Icons.favorite
//                     : Icons.favorite_border_rounded,
//                 color: isSaved ? kRed : kText,
//                 onTap: () => setState(
//                     () => _saved[p['id'].toString()] = !isSaved),
//               ),
//               const SizedBox(height: 8),
//               _circleIconBtn(Icons.share_outlined,
//                   color: kText, onTap: () {}),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _circleIconBtn(
//     IconData icon, {
//     required Color color,
//     required VoidCallback onTap,
//   }) =>
//       GestureDetector(
//         onTap: onTap,
//         child: Container(
//           width: 36,
//           height: 36,
//           decoration: const BoxDecoration(
//             color: Colors.white,
//             shape: BoxShape.circle,
//             boxShadow: [
//               BoxShadow(
//                   color: Colors.black12,
//                   blurRadius: 6,
//                   offset: Offset(0, 2)),
//             ],
//           ),
//           child: Center(child: Icon(icon, size: 18, color: color)),
//         ),
//       );

//   // ── Room type pills ────────────────────────────────────────────────────────

//   Widget _roomTypePills(List<dynamic> rooms) {
//     final pills = rooms.take(3).map<Widget>((r) {
//       final room    = r as Map;
//       final sharing = room['sharing']?.toString() ?? 'Room';
//       final rent    = double.tryParse(room['rent']?.toString() ?? '') ?? 0;
//       final priceLabel =
//           rent > 0 ? '₹${formatIndian(rent.toInt())}' : 'N/A';

//       String shortLabel = sharing;
//       if (sharing.toLowerCase().contains('single'))  shortLabel = 'Private';
//       if (sharing.toLowerCase().contains('double'))  shortLabel = 'Double';
//       if (sharing.toLowerCase() == '3 sharing' ||
//           sharing.toLowerCase().contains('3 shar'))  shortLabel = 'Triple';
//       if (sharing.toLowerCase().contains('4+') ||
//           sharing.toLowerCase().contains('4 shar'))  shortLabel = '4+';

//       return Container(
//         margin: const EdgeInsets.only(right: 8),
//         padding:
//             const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: kBorder, width: 1.5),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(shortLabel,
//                 style: const TextStyle(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w500,
//                     color: kText2)),
//             Container(
//                 margin: const EdgeInsets.symmetric(horizontal: 8),
//                 width: 1,
//                 height: 14,
//                 color: kBorder),
//             Text(priceLabel,
//                 style: const TextStyle(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w700,
//                     color: kText)),
//           ],
//         ),
//       );
//     }).toList();

//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       child: Row(children: pills),
//     );
//   }

//   // ── Owner row ──────────────────────────────────────────────────────────────

//   Widget _ownerRow(
//     Map<String, dynamic> p,
//     String ownerName,
//     String updatedAt,
//   ) {
//     final initials    = _initials(ownerName.isNotEmpty ? ownerName : null);
//     final avatarColor = _avatarColor(ownerName.isNotEmpty ? ownerName : null);
//     final displayName =
//         ownerName.isNotEmpty ? ownerName : 'Property Owner';

//     return Row(
//       children: [
//         Container(
//           width: 40,
//           height: 40,
//           decoration:
//               BoxDecoration(color: avatarColor, shape: BoxShape.circle),
//           child: Center(
//             child: Text(initials,
//                 style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 14,
//                     fontWeight: FontWeight.w700)),
//           ),
//         ),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(displayName,
//                   style: const TextStyle(
//                       fontSize: 13,
//                       fontWeight: FontWeight.w700,
//                       color: kText)),
//               if (updatedAt.isNotEmpty)
//                 Text('Updated $updatedAt',
//                     style: const TextStyle(fontSize: 11, color: kText3)),
//             ],
//           ),
//         ),
//         GestureDetector(
//           onTap: () {},
//           child: Container(
//             width: 40,
//             height: 40,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(10),
//               border: Border.all(color: kBorder, width: 1.5),
//             ),
//             child: const Center(
//               child: Icon(Icons.chat_bubble_outline_rounded,
//                   size: 18, color: kText2),
//             ),
//           ),
//         ),
//         const SizedBox(width: 8),
//         GestureDetector(
//           onTap: () async {
//             final mobile = p['mobileNo']?.toString();
//             if (mobile != null && mobile.isNotEmpty) {
//               final uri = Uri.parse('tel:$mobile');
//               if (await canLaunchUrl(uri)) await launchUrl(uri);
//             }
//           },
//           child: Container(
//             height: 40,
//             padding: const EdgeInsets.symmetric(horizontal: 16),
//             decoration: BoxDecoration(
//               color: kDark,
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: const Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Icon(Icons.phone_outlined, size: 15, color: Colors.white),
//                 SizedBox(width: 6),
//                 Text('Contact',
//                     style: TextStyle(
//                         fontSize: 13,
//                         fontWeight: FontWeight.w700,
//                         color: Colors.white)),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   // ── Bottom Nav Bar ─────────────────────────────────────────────────────────

//   Widget _buildBottomBar() => Container(
//         decoration: const BoxDecoration(
//           color: Colors.white,
//           border: Border(top: BorderSide(color: kBorder)),
//           boxShadow: [
//             BoxShadow(
//                 color: Colors.black12,
//                 blurRadius: 8,
//                 offset: Offset(0, -2)),
//           ],
//         ),
//         child: SafeArea(
//           top: false,
//           child: SizedBox(
//             height: 56,
//             child: Row(
//               children: [
//                 // Sort
//                 Expanded(
//                   child: GestureDetector(
//                     onTap: _openSortSheet,
//                     behavior: HitTestBehavior.opaque,
//                     child: const Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(Icons.swap_vert_rounded,
//                             size: 20, color: kText2),
//                         SizedBox(height: 2),
//                         Text('Sort',
//                             style: TextStyle(
//                                 fontSize: 12,
//                                 fontWeight: FontWeight.w600,
//                                 color: kText2)),
//                       ],
//                     ),
//                   ),
//                 ),
//                 Container(width: 1, height: 36, color: kBorder),

//                 // Premium Filters ← navigates to PremiumFilterScreen
//                 Expanded(
//                   child: GestureDetector(
//                     onTap: _openPremiumFilters,
//                     behavior: HitTestBehavior.opaque,
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Stack(
//                           clipBehavior: Clip.none,
//                           children: [
//                             const Icon(Icons.workspace_premium_rounded,
//                                 size: 20, color: kOrange),
//                             if (_f.hasPremiumFilters)
//                               Positioned(
//                                 top: -4,
//                                 right: -6,
//                                 child: Container(
//                                   width: 8,
//                                   height: 8,
//                                   decoration: const BoxDecoration(
//                                     color: kOrange,
//                                     shape: BoxShape.circle,
//                                   ),
//                                 ),
//                               ),
//                           ],
//                         ),
//                         const SizedBox(height: 2),
//                         const Text('Premium',
//                             style: TextStyle(
//                                 fontSize: 12,
//                                 fontWeight: FontWeight.w600,
//                                 color: kOrange)),
//                       ],
//                     ),
//                   ),
//                 ),
//                 Container(width: 1, height: 36, color: kBorder),

//                 // Filters ← navigates to FilterScreen (or LocationScreen)
//                 Expanded(
//                   child: GestureDetector(
//                     onTap: _openFilters,
//                     behavior: HitTestBehavior.opaque,
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Stack(
//                           clipBehavior: Clip.none,
//                           children: [
//                             const Icon(Icons.tune_rounded,
//                                 size: 20, color: kText2),
//                             if (_f.activeCount > 0)
//                               Positioned(
//                                 top: -4,
//                                 right: -6,
//                                 child: Container(
//                                   width: 14,
//                                   height: 14,
//                                   decoration: const BoxDecoration(
//                                     color: kDark,
//                                     shape: BoxShape.circle,
//                                   ),
//                                   child: Center(
//                                     child: Text(
//                                       '${_f.activeCount}',
//                                       style: const TextStyle(
//                                           color: Colors.white,
//                                           fontSize: 8,
//                                           fontWeight: FontWeight.w800),
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                           ],
//                         ),
//                         const SizedBox(height: 2),
//                         const Text('Filters',
//                             style: TextStyle(
//                                 fontSize: 12,
//                                 fontWeight: FontWeight.w600,
//                                 color: kText2)),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       );

//   // ── Pagination ─────────────────────────────────────────────────────────────

//   Widget _buildPagination() {
//     final total = _totalPages;
//     List<int> pages;
//     if (total <= 5)
//       pages = List.generate(total, (i) => i + 1);
//     else if (_page <= 3)
//       pages = [1, 2, 3, 4, 5];
//     else if (_page >= total - 2)
//       pages = List.generate(5, (i) => total - 4 + i);
//     else
//       pages = [_page - 2, _page - 1, _page, _page + 1, _page + 2];

//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 20),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           _pBtn('<', _page > 1, () {
//             setState(() => _page--);
//             _scrollTop();
//           }),
//           ...pages.map((n) => _pBtn(n.toString(), true, () {
//                 setState(() => _page = n);
//                 _scrollTop();
//               }, active: _page == n)),
//           _pBtn('>', _page < total, () {
//             setState(() => _page++);
//             _scrollTop();
//           }),
//         ],
//       ),
//     );
//   }

//   Widget _pBtn(
//     String label,
//     bool enabled,
//     VoidCallback onTap, {
//     bool active = false,
//   }) =>
//       GestureDetector(
//         onTap: enabled ? onTap : null,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 150),
//           margin: const EdgeInsets.symmetric(horizontal: 3),
//           width: 36,
//           height: 36,
//           decoration: BoxDecoration(
//             color: active ? kDark : Colors.white,
//             border: Border.all(
//                 color: active ? kDark : kBorder, width: 1.5),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Center(
//             child: Text(label,
//                 style: TextStyle(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w600,
//                     color: active
//                         ? Colors.white
//                         : enabled
//                             ? kText2
//                             : kText3)),
//           ),
//         ),
//       );

//   // ── State widgets ──────────────────────────────────────────────────────────

//   Widget _noImg() => Container(
//         height: 220,
//         width: double.infinity,
//         decoration: const BoxDecoration(
//           color: kGreenLight,
//           borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
//         ),
//         child: const Center(
//           child: Icon(Icons.apartment_outlined, size: 48, color: kGreenMid),
//         ),
//       );

//   Widget _buildSkeleton() => ListView.builder(
//         padding: const EdgeInsets.all(14),
//         itemCount: 3,
//         itemBuilder: (_, __) => Container(
//           margin: const EdgeInsets.only(bottom: 16),
//           decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(16)),
//           child: Column(
//             children: [
//               _shim(double.infinity, 220,
//                   radius: const BorderRadius.vertical(
//                       top: Radius.circular(16))),
//               Padding(
//                 padding: const EdgeInsets.all(14),
//                 child: Column(children: [
//                   _shim(double.infinity, 16),
//                   const SizedBox(height: 8),
//                   _shim(200, 12),
//                   const SizedBox(height: 12),
//                   _shim(double.infinity, 40),
//                 ]),
//               ),
//             ],
//           ),
//         ),
//       );

//   Widget _shim(double w, double h, {BorderRadius? radius}) => Container(
//         width: w,
//         height: h,
//         decoration: BoxDecoration(
//           color: const Color(0xFFEEEFF1),
//           borderRadius: radius ?? BorderRadius.circular(6),
//         ),
//       );

//   Widget _buildError() => Center(
//         child: Padding(
//           padding: const EdgeInsets.all(24),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Icon(Icons.wifi_off_rounded, size: 48, color: kText3),
//               const SizedBox(height: 12),
//               Text(_error!,
//                   textAlign: TextAlign.center,
//                   style: const TextStyle(color: kText2, fontSize: 13)),
//               const SizedBox(height: 16),
//               ElevatedButton(
//                 onPressed: _fetchProperties,
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: kDark,
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10)),
//                   elevation: 0,
//                 ),
//                 child: const Text('Retry',
//                     style: TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.bold)),
//               ),
//             ],
//           ),
//         ),
//       );

//   Widget _buildEmpty() => Center(
//         child: Padding(
//           padding: const EdgeInsets.all(40),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Container(
//                 width: 80,
//                 height: 80,
//                 decoration: const BoxDecoration(
//                     color: kGreenLight, shape: BoxShape.circle),
//                 child: const Center(
//                   child: Icon(Icons.apartment_outlined,
//                       size: 40, color: kGreen),
//                 ),
//               ),
//               const SizedBox(height: 16),
//               const Text('No PGs found',
//                   style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                       color: kText)),
//               const SizedBox(height: 6),
//               const Text('Try adjusting your filters',
//                   style: TextStyle(fontSize: 13, color: kText3)),
//               const SizedBox(height: 20),
//               ElevatedButton(
//                 onPressed: () => setState(() {
//                   _f              = _f.resetFilters();
//                   _genderFilter   = '';
//                   _roomTypeFilter = '';
//                   _priceMax       = 0;
//                   _page           = 1;
//                 }),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: kDark,
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10)),
//                   elevation: 0,
//                   padding: const EdgeInsets.symmetric(
//                       horizontal: 24, vertical: 12),
//                 ),
//                 child: const Text('Clear All Filters',
//                     style: TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.bold)),
//               ),
//             ],
//           ),
//         ),
//       );
// }


// ViewAllpropertys.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:rentit/Locations/LocationScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:rentit/main/PropertyDetails.dart';

import 'filter_model.dart';
import 'filter_screen.dart';
import 'premium_filter_screen.dart';

// ── Constants ─────────────────────────────────────────────────────────────────
const String baseUrl       = 'http://10.119.213.103:5000';
const int    kItemsPerPage = 8;

// ── Palette ───────────────────────────────────────────────────────────────────
const Color kDark       = Color(0xFF1A2B40);
const Color kGreen      = Color(0xFF0A7C66);
const Color kGreenLight = Color(0xFFF0FAF4);
const Color kGreenMid   = Color(0xFFD1FAE5);
const Color kText       = Color(0xFF111827);
const Color kText2      = Color(0xFF4B5563);
const Color kText3      = Color(0xFF9CA3AF);
const Color kBorder     = Color(0xFFE5E7EB);
const Color kBg         = Color(0xFFF5F6F8);
const Color kCard       = Colors.white;
const Color kRed        = Color(0xFFEF4444);
const Color kBlue       = Color(0xFF3B82F6);
const Color kOrange     = Color(0xFFF59E0B);

// ── JSON / formatting helpers ─────────────────────────────────────────────────

List<dynamic> parseJson(dynamic val) {
  if (val == null) return [];
  if (val is bool) return [];
  if (val is List) return val;
  if (val is Map) return val.values.toList();
  try {
    final p = jsonDecode(val.toString());
    return p is List ? p : [];
  } catch (_) {
    return [];
  }
}

String? jsonText(dynamic val) {
  if (val == null) return null;
  if (val is String) return val;
  final arr = parseJson(val);
  return arr.isNotEmpty ? arr.join(', ') : null;
}

String formatIndian(int n) {
  if (n <= 0) return '0';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}k';
  return n.toString();
}

String formatIndianFull(int n) {
  if (n <= 0) return '0';
  final s = n.toString();
  if (s.length <= 3) return s;
  final last3 = s.substring(s.length - 3);
  String rest   = s.substring(0, s.length - 3);
  String result = '';
  int count = 0;
  for (int i = rest.length - 1; i >= 0; i--) {
    result = rest[i] + result;
    count++;
    if (count == 2 && i != 0) {
      result = ',$result';
      count  = 0;
    }
  }
  return '$result,$last3';
}

String timeAgo(String? d) {
  if (d == null) return '';
  try {
    final diff = DateTime.now().difference(DateTime.parse(d));
    final days = diff.inDays;
    if (days == 0) return 'Today';
    if (days == 1) return '1 day ago';
    if (days < 7)  return '$days days ago';
    if (days < 30) {
      final w = (days / 7).floor();
      return '$w week${w > 1 ? 's' : ''} ago';
    }
    final m = (days / 30).floor();
    return '$m month${m > 1 ? 's' : ''} ago';
  } catch (_) {
    return '';
  }
}

// ── Amenity helpers ───────────────────────────────────────────────────────────

/// Check amenity using a UI keyword (for card badges like WiFi/Lift/AC).
/// This is only used for display — NOT for filtering.
bool _hasAmenityDisplay(Map p, String kw) {
  final key = kw.toLowerCase().replaceAll(' ', '');

  final pgAm = p['pgAmenities'];
  if (pgAm is Map) {
    if (key == 'wifi'         && pgAm['wifi']         == true) return true;
    if (key == 'powerbackup'  && pgAm['powerBackup']  == true) return true;
    if (key == 'lift'         && pgAm['lift']         == true) return true;
    if (key == 'mess'         && pgAm['mess']         == true) return true;
    if (key == 'refrigerator' && pgAm['refrigerator'] == true) return true;
    if (key == 'laundry'      && pgAm['laundry']      == true) return true;
    if (key == 'roomcleaning' && pgAm['room Cleaning']== true) return true;
    if (key == 'commontv'     && pgAm['common TV']    == true) return true;
  }

  final rooms = parseJson(p['roomType']);
  for (final r in rooms) {
    final ams = parseJson((r as Map)['amenities'])
        .join(' ')
        .toLowerCase()
        .replaceAll(' ', '');
    if (ams.contains(key)) return true;
  }

  final joined = [
    ...parseJson(p['societyAmenities']),
    ...parseJson(p['amenities']),
  ].join(' ').toLowerCase().replaceAll(' ', '');

  return joined.contains(key);
}

/// Check amenity using the stored backend key (for premium filtering).
/// backendKey is the exact key stored in pgAmenities on the backend.
bool _hasAmenityByKey(Map p, String backendKey) {
  // 1. pgAmenities direct key lookup
  final pgAm = p['pgAmenities'];
  if (pgAm is Map && pgAm[backendKey] == true) return true;

  // 2. Room-level amenities (case-insensitive contains)
  final keyLower = backendKey.toLowerCase().replaceAll(' ', '');
  final rooms = parseJson(p['roomType']);
  for (final r in rooms) {
    final ams = parseJson((r as Map)['amenities'])
        .join(' ')
        .toLowerCase()
        .replaceAll(' ', '');
    if (ams.contains(keyLower)) return true;
  }

  // 3. Flat amenities arrays
  final joined = [
    ...parseJson(p['societyAmenities']),
    ...parseJson(p['amenities']),
  ].join(' ').toLowerCase().replaceAll(' ', '');

  return joined.contains(keyLower);
}

// ── Price helpers ─────────────────────────────────────────────────────────────

String? _getPrice(Map p) {
  final rooms = parseJson(p['roomType']);
  if (rooms.isNotEmpty) {
    final rent =
        double.tryParse((rooms[0] as Map)['rent']?.toString() ?? '');
    if (rent != null && rent > 0) return '₹${formatIndian(rent.toInt())}';
  }
  final rent = double.tryParse(
      (p['rent'] ?? p['expectedRent'])?.toString() ?? '');
  if (rent != null && rent > 0) return '₹${formatIndian(rent.toInt())}';
  return null;
}

String _getTitle(Map p) =>
    p['propertyName']?.toString().trim().isNotEmpty == true
        ? p['propertyName'].toString().trim()
        : 'PG Accommodation';

String _getAddress(Map p) {
  final parts = [p['locality'], p['city']]
      .where((e) => e != null && e.toString().trim().isNotEmpty)
      .map((e) => e.toString().trim())
      .toList();
  return parts.isNotEmpty
      ? parts.join(', ')
      : (p['street']?.toString() ?? '');
}

String _genderLabel(Map p) {
  final tenants = parseJson(p['preferredTenant'])
      .map((e) => e.toString().toLowerCase().trim())
      .toList();
  if (tenants.contains('boys') || tenants.contains('male'))   return 'Boys';
  if (tenants.contains('girls') || tenants.contains('female')) return 'Girls';
  return 'Anyone';
}

String _initials(String? name) {
  if (name == null || name.trim().isEmpty) return 'PG';
  final parts = name.trim().split(' ');
  if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  return parts[0]
      .substring(0, parts[0].length >= 2 ? 2 : 1)
      .toUpperCase();
}

Color _avatarColor(String? name) {
  final colors = [
    const Color(0xFFE91E63), const Color(0xFF9C27B0),
    const Color(0xFF3F51B5), const Color(0xFF2196F3),
    const Color(0xFF009688), const Color(0xFF4CAF50),
    const Color(0xFFFF5722), const Color(0xFF795548),
  ];
  if (name == null) return colors[0];
  return colors[name.codeUnitAt(0) % colors.length];
}

// ── Master filter function ────────────────────────────────────────────────────

List<dynamic> applyFilters(List<dynamic> properties, PgFilterModel f) {
  List<dynamic> list = List.from(properties);

  // ── City ──────────────────────────────────────────────────────────────────
  if (f.city.isNotEmpty) {
    list = list.where((p) {
      final city = (p as Map)['city']?.toString().toLowerCase().trim() ?? '';
      return city == f.city.toLowerCase().trim();
    }).toList();
  }

  // ── Locality ──────────────────────────────────────────────────────────────
  if (f.locality.isNotEmpty) {
    final q = f.locality.toLowerCase();
    list = list.where((p) {
      final m = p as Map;
      return (m['locality']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['street']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['landmark']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
  }

  // ── Free-text search ──────────────────────────────────────────────────────
  if (f.search.isNotEmpty) {
    final q = f.search.toLowerCase();
    list = list.where((p) {
      final m = p as Map;
      return (m['locality']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['street']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['landmark']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['propertyName']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['city']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
  }

  // ── PG For → preferredTenant ──────────────────────────────────────────────
  if (f.pgFor.isNotEmpty && f.pgFor != 'Anyone') {
    final want = f.pgFor.toLowerCase().trim();
    list = list.where((p) {
      final tenants = parseJson((p as Map)['preferredTenant'])
          .map((e) => e.toString().toLowerCase().trim())
          .toList();
      if (tenants.isEmpty) return true;
      return tenants.contains(want) ||
          tenants.contains('anyone') ||
          tenants.contains('any');
    }).toList();
  }

  // ── Room Type → roomType[].sharing ────────────────────────────────────────
  if (f.sharingTypes.isNotEmpty) {
    list = list.where((p) {
      final rooms = parseJson((p as Map)['roomType']);
      if (rooms.isEmpty) return false;
      return rooms.any((r) {
        final sharing =
            (r as Map)['sharing']?.toString().toLowerCase().trim() ?? '';
        return f.sharingTypes.any(
          (s) =>
              sharing.contains(s.toLowerCase().trim()) ||
              s.toLowerCase().trim().contains(sharing),
        );
      });
    }).toList();
  }

  // ── Preferred Tenant → preferredGuests ───────────────────────────────────
  if (f.preferredTenant.isNotEmpty && f.preferredTenant != 'Anyone') {
    final want = f.preferredTenant.toLowerCase().trim();
    list = list.where((p) {
      final guests = parseJson((p as Map)['preferredGuests'])
          .map((e) => e.toString().toLowerCase().trim())
          .toList();
      if (guests.isEmpty) return true;
      return guests.any(
              (g) => g == want || g.contains(want) || want.contains(g)) ||
          guests.contains('anyone') ||
          guests.contains('any');
    }).toList();
  }

  // ── Availability → availableFrom ──────────────────────────────────────────
  if (f.availability.isNotEmpty) {
    final now = DateTime.now();
    list = list.where((p) {
      final avFrom = (p as Map)['availableFrom']?.toString();
      if (avFrom == null || avFrom.isEmpty) return true;
      final dt = DateTime.tryParse(avFrom);
      if (dt == null) return true;
      if (f.availability == 'Immediately')
        return !dt.isAfter(now);
      if (f.availability == 'Within 15 days')
        return !dt.isAfter(now.add(const Duration(days: 15)));
      if (f.availability == 'Within 30 days')
        return !dt.isAfter(now.add(const Duration(days: 30)));
      return true;
    }).toList();
  }

  // ── Parking → parking field ───────────────────────────────────────────────
  if (f.parking.isNotEmpty) {
    list = list.where((p) {
      final pkRaw = (p as Map)['parking'];
      final pk =
          pkRaw == null ? '' : pkRaw.toString().toLowerCase().trim();
      final hasParking = pk == 'bike' || pk == 'car' || pk == 'both';
      final noParking  = pk.isEmpty || pk == 'none';
      if (f.parking.toLowerCase() == 'yes') return hasParking;
      if (f.parking.toLowerCase() == 'no')  return noParking;
      return true;
    }).toList();
  }

  // ── Food Included → foodIncluded (bool) ──────────────────────────────────
  if (f.foodIncluded != null) {
    list = list.where((p) {
      final fi       = (p as Map)['foodIncluded'];
      final included = fi == true || fi?.toString() == 'true';
      return f.foodIncluded! ? included : !included;
    }).toList();
  }

  // ── Rent range → roomType[].rent ─────────────────────────────────────────
  if (f.rentMin > 0 || (f.rentMax > 0 && f.rentMax < 1000000)) {
    list = list.where((p) {
      final rooms = parseJson((p as Map)['roomType']);
      if (rooms.isEmpty) return true;
      return rooms.any((r) {
        final rentRaw = (r as Map)['rent'];
        double rent = 0;
        if (rentRaw is num) {
          rent = rentRaw.toDouble();
        } else if (rentRaw != null) {
          rent = double.tryParse(rentRaw.toString()) ?? 0;
        }
        if (rent <= 0) return true;
        final minOk = f.rentMin <= 0 || rent >= f.rentMin;
        final maxOk =
            f.rentMax <= 0 || f.rentMax >= 1000000 || rent <= f.rentMax;
        return minOk && maxOk;
      });
    }).toList();
  }

  // ── Premium: Amenities ────────────────────────────────────────────────────
  // _f.amenities stores backend keys (e.g. 'wifi', 'lift', 'commonTV')
  if (f.amenities.isNotEmpty) {
    list = list.where((p) {
      return f.amenities.every(
          (key) => _hasAmenityByKey(p as Map, key));
    }).toList();
  }

  // ── Premium: Restrictions / House Rules ──────────────────────────────────
  // _f.restrictions stores backend keys (e.g. 'smoking', 'drinking')
  // Backend: houseRules: { nonVeg, smoking, drinking, loudMusic, girlsEntry }
  if (f.restrictions.isNotEmpty) {
    list = list.where((p) {
      final houseRules = (p as Map)['houseRules'];
      if (houseRules == null || houseRules is! Map) return false;
      // PG must enforce ALL selected restrictions
      return f.restrictions.every((key) => houseRules[key] == true);
    }).toList();
  }

  return list;
}

// ─────────────────────────────────────────────────────────────────────────────
// AllPropertiesScreen
// ─────────────────────────────────────────────────────────────────────────────

class AllPropertiesScreen extends StatefulWidget {
  final Map<String, String> queryParams;
  const AllPropertiesScreen({super.key, this.queryParams = const {}});

  @override
  State<AllPropertiesScreen> createState() => _AllPropertiesScreenState();
}

class _AllPropertiesScreenState extends State<AllPropertiesScreen> {
  // ── Data ──────────────────────────────────────────────────────────────────
  List<dynamic> _properties = [];
  bool   _loading = true;
  String? _error;

  // ── Filters ───────────────────────────────────────────────────────────────
  late PgFilterModel _f;

  // ── Quick-filter bar state ────────────────────────────────────────────────
  String _genderFilter   = '';
  String _roomTypeFilter = '';
  double _priceMax       = 0;

  // ── Pagination ────────────────────────────────────────────────────────────
  int _page = 1;

  // ── Saved / UI ────────────────────────────────────────────────────────────
  final Map<String, bool> _saved = {};
  final ScrollController _scrollCtrl = ScrollController();

  // ── Sort ──────────────────────────────────────────────────────────────────
  String _sortBy = 'newest';

  @override
  void initState() {
    super.initState();
    _f = PgFilterModel.fromQueryParams(widget.queryParams);
    _fetchProperties();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Map<String, String>) {
      setState(() {
        _f    = PgFilterModel.fromQueryParams(args);
        _page = 1;
      });
    }
  }

  // ── Network ───────────────────────────────────────────────────────────────

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> _fetchProperties() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error   = null;
    });

    try {
      final token = await _getToken();

      final res = await http.get(
        Uri.parse('$baseUrl/property/all'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );

      if (!mounted) return;

      final ct = res.headers['content-type'] ?? '';
      if (!ct.contains('application/json')) {
        throw Exception('Server error (${res.statusCode})');
      }

      if (res.statusCode != 200) {
        throw Exception(
          (jsonDecode(res.body) as Map)['message'] ?? 'Error ${res.statusCode}',
        );
      }

      final all = jsonDecode(res.body) as List<dynamic>;

      if (!mounted) return;

      setState(() {
        _properties = all.where((p) {
          final m  = p as Map;
          if (m['id'] == null) return false;
          final t  = (m['propertyType']  ?? '').toString().toLowerCase();
          final t2 = (m['propertyType2'] ?? '').toString().toLowerCase();
          final c  = (m['category']      ?? '').toString().toLowerCase();
          return t == 'pg' ||
              t2 == 'pg' ||
              c == 'pg' ||
              t.contains('pg') ||
              c.contains('pg') ||
              t.contains('hostel');
        }).toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  // ── Computed list ─────────────────────────────────────────────────────────

  List<dynamic> get _filtered {
    // 1. Apply PgFilterModel (includes premium filters)
    List<dynamic> list = applyFilters(_properties, _f);

    // 2. Quick-filter bar
    if (_genderFilter.isNotEmpty) {
      list = list.where((p) {
        final label = _genderLabel(p as Map);
        if (_genderFilter == 'Anyone') return true;
        return label == _genderFilter || label == 'Anyone';
      }).toList();
    }

    if (_roomTypeFilter.isNotEmpty) {
      list = list.where((p) {
        final rooms = parseJson((p as Map)['roomType']);
        return rooms.any((r) {
          final sharing =
              (r as Map)['sharing']?.toString().toLowerCase().trim() ?? '';
          final q = _roomTypeFilter.toLowerCase().trim();
          return sharing.contains(q) || q.contains(sharing);
        });
      }).toList();
    }

    if (_priceMax > 0) {
      list = list.where((p) {
        final rooms = parseJson((p as Map)['roomType']);
        if (rooms.isEmpty) return true;
        return rooms.any((r) {
          final rent =
              double.tryParse((r as Map)['rent']?.toString() ?? '') ?? 0;
          return rent <= _priceMax;
        });
      }).toList();
    }

    // 3. Sort
    list = List.from(list);
    list.sort((a, b) {
      if (_sortBy == 'price-low' || _sortBy == 'price-high') {
        double price(dynamic p) {
          final rooms = parseJson((p as Map)['roomType']);
          if (rooms.isNotEmpty)
            return double.tryParse(
                    (rooms[0] as Map)['rent']?.toString() ?? '') ?? 0;
          return 0;
        }
        return _sortBy == 'price-low'
            ? price(a).compareTo(price(b))
            : price(b).compareTo(price(a));
      }
      final da = DateTime.tryParse(
              (a as Map)['createdAt']?.toString() ?? '') ??
          DateTime(2000);
      final db = DateTime.tryParse(
              (b as Map)['createdAt']?.toString() ?? '') ??
          DateTime(2000);
      return _sortBy == 'newest' ? db.compareTo(da) : da.compareTo(db);
    });

    return list;
  }

  int get _totalPages =>
      (_filtered.length / kItemsPerPage).ceil().clamp(1, 99999);

  List<dynamic> get _paginated {
    final f     = _filtered;
    final start = (_page - 1) * kItemsPerPage;
    final end   = (start + kItemsPerPage).clamp(0, f.length);
    return start < f.length ? f.sublist(start, end) : [];
  }

  void _scrollTop() {
    if (_scrollCtrl.hasClients)
      _scrollCtrl.animateTo(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  // ── Open standard filter ──────────────────────────────────────────────────

  void _openFilters() {
    if (_f.city.isEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const LocationScreen(),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => FilterScreen(
          initial:       _f,
          allProperties: _properties,
          onApply: (updated) => setState(() {
            _f    = updated;
            _page = 1;
          }),
        ),
      ),
    );
  }

  // ── Open premium filter ───────────────────────────────────────────────────

  void _openPremiumFilters() {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PremiumFilterScreen(
          initial:       _f,
          allProperties: _properties,
          onApply: (updated) => setState(() {
            _f    = updated;
            _page = 1;
          }),
        ),
      ),
    );
  }

  // ── Sort bottom sheet ─────────────────────────────────────────────────────

  void _openSortSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        const opts = {
          'newest':     'Newest First',
          'oldest':     'Oldest First',
          'price-low':  'Price: Low → High',
          'price-high': 'Price: High → Low',
        };
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Sort By',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: kText)),
              const SizedBox(height: 12),
              ...opts.entries.map((e) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Radio<String>(
                      value:      e.key,
                      groupValue: _sortBy,
                      activeColor: kDark,
                      onChanged: (v) {
                        setState(() {
                          _sortBy = v!;
                          _page   = 1;
                        });
                        Navigator.pop(context);
                      },
                    ),
                    title: Text(e.value,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: _sortBy == e.key
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: kText)),
                  )),
            ],
          ),
        );
      },
    );
  }

  // ── Quick-filter dropdown sheets ──────────────────────────────────────────

  void _openGenderDropdown() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _dropdownSheet(
        'Gender (Preferred Tenant)',
        ['Any', 'Boys', 'Girls', 'Anyone'],
        (v) => setState(() {
          _genderFilter = v == 'Any' ? '' : v;
          _page         = 1;
        }),
      ),
    );
  }

  void _openRoomTypeDropdown() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _dropdownSheet(
        'Room Type',
        ['Any', 'Single room', 'Double sharing', '3 Sharing', '4+ Sharing'],
        (v) => setState(() {
          _roomTypeFilter = v == 'Any' ? '' : v;
          _page           = 1;
        }),
      ),
    );
  }

  void _openPriceDropdown() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _dropdownSheet(
        'Max Rent',
        ['Any', '₹5,000', '₹8,000', '₹12,000', '₹20,000', '₹30,000+'],
        (v) {
          double max = 0;
          if (v == '₹5,000')  max = 5000;
          if (v == '₹8,000')  max = 8000;
          if (v == '₹12,000') max = 12000;
          if (v == '₹20,000') max = 20000;
          if (v == '₹30,000+') max = 30000;
          setState(() {
            _priceMax = max;
            _page     = 1;
          });
        },
      ),
    );
  }

  Widget _dropdownSheet(
    String title,
    List<String> opts,
    void Function(String) onPick,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: kText)),
          const SizedBox(height: 12),
          ...opts.map((o) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(o,
                    style: const TextStyle(fontSize: 14, color: kText)),
                onTap: () {
                  onPick(o);
                  Navigator.pop(context);
                },
              )),
        ],
      ),
    );
  }

  // ══════════════════════════════════ BUILD ═════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildFilterBar(),
          if (_f.hasPremiumFilters) _buildPremiumBadge(),
          Expanded(
            child: _loading
                ? _buildSkeleton()
                : _error != null
                    ? _buildError()
                    : _buildList(),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────

  PreferredSizeWidget _buildAppBar() => AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: kText),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            const Text(
              'RENT',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: kText,
                  letterSpacing: 1.5),
            ),
            if (_filtered.isNotEmpty)
              Text(
                '${_filtered.length} PG${_filtered.length == 1 ? '' : 's'} found',
                style: const TextStyle(
                    fontSize: 11, color: kText3, fontWeight: FontWeight.w400),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline_rounded,
                size: 22, color: kText),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.favorite_border_rounded,
                size: 22, color: kText),
            onPressed: () {},
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: kBorder),
        ),
      );

  // ── Filter Bar ────────────────────────────────────────────────────────────

  Widget _buildFilterBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              _filterIconPill(),
              const SizedBox(width: 8),
              _localityPill(),
              const SizedBox(width: 8),
              _dropdownPill(
                label:  _genderFilter.isEmpty ? 'Gender' : _genderFilter,
                active: _genderFilter.isNotEmpty,
                onTap:  _openGenderDropdown,
              ),
              const SizedBox(width: 8),
              _dropdownPill(
                label:  _roomTypeFilter.isEmpty ? 'Room Type' : _roomTypeFilter,
                active: _roomTypeFilter.isNotEmpty,
                onTap:  _openRoomTypeDropdown,
              ),
              const SizedBox(width: 8),
              _dropdownPill(
                label: _priceMax > 0
                    ? '≤ ₹${formatIndianFull(_priceMax.toInt())}'
                    : 'Price',
                active: _priceMax > 0,
                onTap:  _openPriceDropdown,
              ),
            ],
          ),
        ),
      );

  Widget _filterIconPill() => GestureDetector(
        onTap: _openFilters,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 40,
              decoration: BoxDecoration(
                color: kDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Icon(Icons.tune_rounded, size: 18, color: Colors.white),
              ),
            ),
            if (_f.activeCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: kOrange,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${_f.activeCount}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _localityPill() {
    final locality = _f.locality.isNotEmpty
        ? _f.locality
        : _f.city.isNotEmpty
            ? _f.city
            : 'All PGs';
    final isActive = _f.locality.isNotEmpty || _f.city.isNotEmpty;

    return GestureDetector(
      onTap: () {
        setState(() {
          _f    = _f.copyWith(city: '', locality: '');
          _page = 1;
        });
      },
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isActive ? kDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? kDark : const Color(0xFF3D3D3D),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_on_outlined,
                size: 15, color: isActive ? Colors.white : kText2),
            const SizedBox(width: 5),
            Text(locality,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isActive ? Colors.white : kText2)),
            if (isActive) ...[
              const SizedBox(width: 6),
              Icon(Icons.close_rounded,
                  size: 14, color: Colors.white.withOpacity(0.8)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dropdownPill({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: active ? kDark : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? kDark : const Color(0xFF3D3D3D),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: active ? Colors.white : kText2)),
              const SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: active ? Colors.white : kText3),
            ],
          ),
        ),
      );

  // ── Premium badge strip ───────────────────────────────────────────────────

  Widget _buildPremiumBadge() => GestureDetector(
        onTap: _openPremiumFilters,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: kOrange.withOpacity(0.08),
          child: Row(
            children: [
              const Icon(Icons.workspace_premium_rounded,
                  color: kOrange, size: 14),
              const SizedBox(width: 6),
              Text(
                '${_f.amenities.length + _f.nearby.length + _f.restrictions.length}'
                ' premium filters active — tap to edit',
                style: const TextStyle(
                    color: kOrange, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() {
                  _f = _f.copyWith(
                    amenities:    [],
                    nearby:       [],
                    restrictions: [],
                    premiumSort:  '',
                  );
                  _page = 1;
                }),
                child:
                    const Icon(Icons.close_rounded, color: kOrange, size: 16),
              ),
            ],
          ),
        ),
      );

  // ── List ──────────────────────────────────────────────────────────────────

  Widget _buildList() {
    final filtered  = _filtered;
    final paginated = _paginated;

    if (filtered.isEmpty) return _buildEmpty();

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      itemCount: paginated.length + (_totalPages > 1 ? 1 : 0),
      itemBuilder: (ctx, i) {
        if (i == paginated.length) return _buildPagination();
        return _buildCard(paginated[i] as Map<String, dynamic>);
      },
    );
  }

  // ── Property Card ─────────────────────────────────────────────────────────

  Widget _buildCard(Map<String, dynamic> p) {
    final isSaved = _saved[p['id']?.toString()] ?? false;
    final images  = (p['images'] as List<dynamic>? ?? []);
    final rooms   = parseJson(p['roomType']);

    final ownerName = p['ownerName']?.toString() ??
        p['contactName']?.toString() ?? '';
    final updatedAt = timeAgo(
        p['updatedAt']?.toString() ?? p['createdAt']?.toString());

    final hasWifi = _hasAmenityDisplay(p, 'wifi');
    final hasLift = _hasAmenityDisplay(p, 'lift') ||
        _hasAmenityDisplay(p, 'elevator');
    final hasAC = rooms.isNotEmpty &&
        parseJson((rooms[0] as Map)['amenities'])
            .join(' ')
            .toLowerCase()
            .contains('ac');

    final amenityList = <String>[
      if (hasWifi) 'WiFi',
      if (hasLift) 'Lift',
      if (hasAC) 'AC',
    ];

    final double rating =
        double.tryParse(p['rating']?.toString() ?? '') ?? 4.0;
    final int reviewCount =
        int.tryParse(p['reviewCount']?.toString() ?? '') ?? 0;

    String? pricePerBed;
    if (rooms.isNotEmpty) {
      final rent =
          double.tryParse((rooms[0] as Map)['rent']?.toString() ?? '') ?? 0;
      if (rent > 0) pricePerBed = '₹${formatIndianFull(rent.toInt())}';
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        final rawId = p['id'] ?? p['propertyId'];
        if (rawId == null) return;
        final id = int.tryParse(rawId.toString());
        if (id == null || id <= 0) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PropertyDetailScreen(propertyId: id),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardImage(p, images, isSaved),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + Rating
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(_getTitle(p),
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: kText,
                                height: 1.2)),
                      ),
                      const SizedBox(width: 8),
                      if (reviewCount > 0)
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                size: 14, color: kOrange),
                            const SizedBox(width: 2),
                            Text(
                              '${rating.toStringAsFixed(1)} ($reviewCount)',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: kText2),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Location
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 13, color: kText3),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(_getAddress(p),
                            style: const TextStyle(
                                fontSize: 12, color: kText3),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Gender badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${_genderLabel(p)} PG',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: kText2),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Amenities
                  if (amenityList.isNotEmpty)
                    Row(
                      children: [
                        ...amenityList.take(3).expand((a) => [
                              Text(a,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: kText2,
                                      fontWeight: FontWeight.w500)),
                              const Padding(
                                padding:
                                    EdgeInsets.symmetric(horizontal: 5),
                                child: Text('·',
                                    style: TextStyle(
                                        fontSize: 12, color: kText3)),
                              ),
                            ]).toList()
                          ..removeLast(),
                      ],
                    ),

                  // Price per bed
                  if (pricePerBed != null) ...[
                    const SizedBox(height: 6),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: pricePerBed,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: kText),
                          ),
                          const TextSpan(
                            text: ' / bed',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: kText3),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),
                  if (rooms.isNotEmpty) _roomTypePills(rooms),
                  const SizedBox(height: 14),
                  Container(height: 1, color: kBorder),
                  const SizedBox(height: 12),
                  _ownerRow(p, ownerName, updatedAt),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Card image ─────────────────────────────────────────────────────────────

  Widget _cardImage(
    Map<String, dynamic> p,
    List<dynamic> images,
    bool isSaved,
  ) {
    final photoCount = images.length;
    return Stack(
      children: [
        ClipRRect(
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(16)),
          child: images.isNotEmpty
              ? Image.network(
                  images[0].toString(),
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _noImg(),
                )
              : _noImg(),
        ),
        Positioned(
          bottom: 10,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.photo_camera_outlined,
                    size: 12, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  '1/${photoCount > 0 ? photoCount : 1}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 10,
          right: 10,
          child: Column(
            children: [
              _circleIconBtn(
                isSaved ? Icons.favorite : Icons.favorite_border_rounded,
                color: isSaved ? kRed : kText,
                onTap: () =>
                    setState(() => _saved[p['id'].toString()] = !isSaved),
              ),
              const SizedBox(height: 8),
              _circleIconBtn(Icons.share_outlined,
                  color: kText, onTap: () {}),
            ],
          ),
        ),
      ],
    );
  }

  Widget _circleIconBtn(
    IconData icon, {
    required Color color,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, 2)),
            ],
          ),
          child: Center(child: Icon(icon, size: 18, color: color)),
        ),
      );

  // ── Room type pills ────────────────────────────────────────────────────────

  Widget _roomTypePills(List<dynamic> rooms) {
    final pills = rooms.take(3).map<Widget>((r) {
      final room    = r as Map;
      final sharing = room['sharing']?.toString() ?? 'Room';
      final rent    = double.tryParse(room['rent']?.toString() ?? '') ?? 0;
      final priceLabel =
          rent > 0 ? '₹${formatIndian(rent.toInt())}' : 'N/A';

      String shortLabel = sharing;
      if (sharing.toLowerCase().contains('single'))  shortLabel = 'Private';
      if (sharing.toLowerCase().contains('double'))  shortLabel = 'Double';
      if (sharing.toLowerCase() == '3 sharing' ||
          sharing.toLowerCase().contains('3 shar'))  shortLabel = 'Triple';
      if (sharing.toLowerCase().contains('4+') ||
          sharing.toLowerCase().contains('4 shar'))  shortLabel = '4+';

      return Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kBorder, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(shortLabel,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: kText2)),
            Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: 1,
                height: 14,
                color: kBorder),
            Text(priceLabel,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: kText)),
          ],
        ),
      );
    }).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: pills),
    );
  }

  // ── Owner row ──────────────────────────────────────────────────────────────

  Widget _ownerRow(
    Map<String, dynamic> p,
    String ownerName,
    String updatedAt,
  ) {
    final initials    = _initials(ownerName.isNotEmpty ? ownerName : null);
    final avatarColor = _avatarColor(ownerName.isNotEmpty ? ownerName : null);
    final displayName = ownerName.isNotEmpty ? ownerName : 'Property Owner';

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration:
              BoxDecoration(color: avatarColor, shape: BoxShape.circle),
          child: Center(
            child: Text(initials,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(displayName,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: kText)),
              if (updatedAt.isNotEmpty)
                Text('Updated $updatedAt',
                    style:
                        const TextStyle(fontSize: 11, color: kText3)),
            ],
          ),
        ),
        GestureDetector(
          onTap: () {},
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kBorder, width: 1.5),
            ),
            child: const Center(
              child: Icon(Icons.chat_bubble_outline_rounded,
                  size: 18, color: kText2),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () async {
            final mobile = p['mobileNo']?.toString();
            if (mobile != null && mobile.isNotEmpty) {
              final uri = Uri.parse('tel:$mobile');
              if (await canLaunchUrl(uri)) await launchUrl(uri);
            }
          },
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: kDark,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.phone_outlined, size: 15, color: Colors.white),
                SizedBox(width: 6),
                Text('Contact',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Bottom Nav Bar ─────────────────────────────────────────────────────────

  Widget _buildBottomBar() => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: kBorder)),
          boxShadow: [
            BoxShadow(
                color: Colors.black12,
                blurRadius: 8,
                offset: Offset(0, -2)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                // Sort
                Expanded(
                  child: GestureDetector(
                    onTap: _openSortSheet,
                    behavior: HitTestBehavior.opaque,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.swap_vert_rounded, size: 20, color: kText2),
                        SizedBox(height: 2),
                        Text('Sort',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: kText2)),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, height: 36, color: kBorder),

                // Premium Filters
                Expanded(
                  child: GestureDetector(
                    onTap: _openPremiumFilters,
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.workspace_premium_rounded,
                                size: 20, color: kOrange),
                            if (_f.hasPremiumFilters)
                              Positioned(
                                top: -4,
                                right: -6,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: kOrange,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text('Premium',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: kOrange)),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, height: 36, color: kBorder),

                // Filters
                Expanded(
                  child: GestureDetector(
                    onTap: _openFilters,
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.tune_rounded,
                                size: 20, color: kText2),
                            if (_f.activeCount > 0)
                              Positioned(
                                top: -4,
                                right: -6,
                                child: Container(
                                  width: 14,
                                  height: 14,
                                  decoration: const BoxDecoration(
                                    color: kDark,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${_f.activeCount}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text('Filters',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: kText2)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  // ── Pagination ─────────────────────────────────────────────────────────────

  Widget _buildPagination() {
    final total = _totalPages;
    List<int> pages;
    if (total <= 5)
      pages = List.generate(total, (i) => i + 1);
    else if (_page <= 3)
      pages = [1, 2, 3, 4, 5];
    else if (_page >= total - 2)
      pages = List.generate(5, (i) => total - 4 + i);
    else
      pages = [_page - 2, _page - 1, _page, _page + 1, _page + 2];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _pBtn('<', _page > 1, () {
            setState(() => _page--);
            _scrollTop();
          }),
          ...pages.map((n) => _pBtn(n.toString(), true, () {
                setState(() => _page = n);
                _scrollTop();
              }, active: _page == n)),
          _pBtn('>', _page < total, () {
            setState(() => _page++);
            _scrollTop();
          }),
        ],
      ),
    );
  }

  Widget _pBtn(
    String label,
    bool enabled,
    VoidCallback onTap, {
    bool active = false,
  }) =>
      GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: active ? kDark : Colors.white,
            border: Border.all(
                color: active ? kDark : kBorder, width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: active
                        ? Colors.white
                        : enabled
                            ? kText2
                            : kText3)),
          ),
        ),
      );

  // ── State widgets ──────────────────────────────────────────────────────────

  Widget _noImg() => Container(
        height: 220,
        width: double.infinity,
        decoration: const BoxDecoration(
          color: kGreenLight,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: const Center(
          child: Icon(Icons.apartment_outlined, size: 48, color: kGreenMid),
        ),
      );

  Widget _buildSkeleton() => ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: 3,
        itemBuilder: (_, __) => Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              _shim(double.infinity, 220,
                  radius: const BorderRadius.vertical(
                      top: Radius.circular(16))),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  _shim(double.infinity, 16),
                  const SizedBox(height: 8),
                  _shim(200, 12),
                  const SizedBox(height: 12),
                  _shim(double.infinity, 40),
                ]),
              ),
            ],
          ),
        ),
      );

  Widget _shim(double w, double h, {BorderRadius? radius}) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: const Color(0xFFEEEFF1),
          borderRadius: radius ?? BorderRadius.circular(6),
        ),
      );

  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48, color: kText3),
              const SizedBox(height: 12),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kText2, fontSize: 13)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchProperties,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kDark,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: const Text('Retry',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );

  Widget _buildEmpty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                    color: kGreenLight, shape: BoxShape.circle),
                child: const Center(
                  child: Icon(Icons.apartment_outlined,
                      size: 40, color: kGreen),
                ),
              ),
              const SizedBox(height: 16),
              const Text('No PGs found',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: kText)),
              const SizedBox(height: 6),
              const Text('Try adjusting your filters',
                  style: TextStyle(fontSize: 13, color: kText3)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => setState(() {
                  _f              = _f.resetFilters();
                  _genderFilter   = '';
                  _roomTypeFilter = '';
                  _priceMax       = 0;
                  _page           = 1;
                }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kDark,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                ),
                child: const Text('Clear All Filters',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
}