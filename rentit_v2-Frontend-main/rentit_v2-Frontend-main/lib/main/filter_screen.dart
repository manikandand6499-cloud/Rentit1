// filter_screen.dart
// Full-screen filter UI — pixel-close match to the provided design.
// Call via:  Navigator.push(context, MaterialPageRoute(builder: (_) =>
//   FilterScreen(initial: currentFilter, allProperties: _properties,
//     onApply: (f) => setState(() => _filter = f))));

import 'dart:convert';
import 'package:flutter/material.dart';
import 'filter_model.dart';

// ── Theme tokens (keep in sync with ViewAllpropertys.dart) ──────────────────

const Color _kGreen      = Color(0xFF0A7C66);
const Color _kGreenDark  = Color(0xFF085F4E);
const Color _kGreenLight = Color(0xFFF0FAF4);
const Color _kGreenMid   = Color(0xFFD1FAE5);
const Color _kText       = Color(0xFF1A1A2E);
const Color _kText2      = Color(0xFF4B5563);
const Color _kText3      = Color(0xFF9CA3AF);
const Color _kBorder     = Color(0xFFE5E7EB);
const Color _kBg         = Color(0xFFF5F6F8);

// ── Helpers ─────────────────────────────────────────────────────────────────

List<dynamic> _parseJson(dynamic val) {
  if (val == null) return [];
  if (val is List) return val;
  try {
    final p = jsonDecode(val.toString());
    return p is List ? p : [];
  } catch (_) {
    return [];
  }
}

/// Returns the cheapest rent across all roomType entries for a property.
double? _minRent(Map p) {
  final rooms = _parseJson(p['roomType']);
  double? min;
  for (final r in rooms) {
    final v = double.tryParse((r as Map)['rent']?.toString() ?? '');
    if (v != null && v > 0) {
      if (min == null || v < min) min = v;
    }
  }
  return min ?? double.tryParse((p['rent'] ?? p['expectedRent'])?.toString() ?? '');
}

String _rupee(double v) {
  if (v >= 100000) return '₹${(v / 100000).toStringAsFixed(v % 100000 == 0 ? 0 : 1)}L';
  if (v >= 1000)  return '₹${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}K';
  return '₹${v.toInt()}';
}

// ─────────────────────────────────────────────────────────────────────────────

class FilterScreen extends StatefulWidget {
  final PgFilterModel initial;
  final List<dynamic> allProperties;   // pass _properties so live count works
  final void Function(PgFilterModel) onApply;

  const FilterScreen({
    super.key,
    required this.initial,
    required this.allProperties,
    required this.onApply,
  });

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late PgFilterModel _f;

  // locality search controller (mirrors what user typed)
  final _localCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _f = widget.initial.copyWith();
    _localCtrl.text = _f.locality.isNotEmpty ? _f.locality : _f.search;
  }

  @override
  void dispose() {
    _localCtrl.dispose();
    super.dispose();
  }

  // ── Live result count ────────────────────────────────────────────────────

  int get _liveCount => _applyFilters(widget.allProperties, _f).length;

  // ── Apply ────────────────────────────────────────────────────────────────

  void _apply() {
    widget.onApply(_f);
    Navigator.pop(context);
  }

  void _reset() => setState(() {
        _f = _f.resetFilters();
        _localCtrl.clear();
      });

  // ══════════════════════════════ BUILD ════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close, color: _kText),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Filters',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _kText,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _kText),
            onPressed: _reset,
            tooltip: 'Reset all',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _kBorder),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Locality / Area
            _localitySection(),
            _divider(),

            // 2. Search Type toggle
            _searchTypeSection(),
            _divider(),

            // 3. Rent Range
            _rentRangeSection(),
            _divider(),

            // 4. PG For
            _sectionTitle('PG For'),
            const SizedBox(height: 12),
            _pgForRow(),
            _divider(),

            // 5. Room Type (Sharing)
            _sectionTitle('Room Type (Sharing)'),
            const SizedBox(height: 12),
            _roomTypeRow(),
            _divider(),

            // 6. Preferred Tenant
            _sectionTitle('Preferred Tenant'),
            const SizedBox(height: 12),
            _preferredTenantRow(),
            _divider(),

            // 7. Availability
            _sectionTitle('Availability'),
            const SizedBox(height: 12),
            _availabilityRow(),
            _divider(),

            // 8. Parking + Food (side-by-side)
            _parkingFoodRow(),
          ],
        ),
      ),

      // ── Bottom apply button ────────────────────────────────────────────
      bottomSheet: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _kBorder)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).padding.bottom + 14,
        ),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _apply,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kText, // dark button like the design
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'APPLY FILTERS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$_liveCount PG${_liveCount == 1 ? '' : 'S'}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Locality section ──────────────────────────────────────────────────────

  Widget _localitySection() {
    final confirmed = _f.locality.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: confirmed ? _kGreenLight : _kBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: confirmed ? _kGreen : _kBorder,
              width: confirmed ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: confirmed ? _kGreen : _kText3,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _localCtrl,
                  style: TextStyle(
                    fontSize: 14,
                    color: confirmed ? _kGreen : _kText,
                    fontWeight:
                        confirmed ? FontWeight.w600 : FontWeight.normal,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'Select Locality / Area',
                    hintStyle: TextStyle(fontSize: 14, color: _kText3),
                  ),
                  onChanged: (v) => setState(() {
                    _f = _f.copyWith(locality: '', search: v);
                  }),
                ),
              ),
              if (confirmed)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _f = _f.copyWith(locality: '', search: '');
                      _localCtrl.clear();
                    }),
                    child: const Icon(Icons.close, size: 16, color: _kText3),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: _kText3,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Search type toggle ────────────────────────────────────────────────────

  Widget _searchTypeSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _sectionTitle('Search Type'),
      const SizedBox(height: 12),
      Container(
        height: 46,
        decoration: BoxDecoration(
          color: _kBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            _stToggle(
              Icons.location_on_outlined,
              'Locality Search',
              !_f.searchAlongMetro,
              () => setState(() => _f = _f.copyWith(searchAlongMetro: false)),
            ),
            Container(width: 1, color: _kBorder),
            _stToggle(
              Icons.directions_transit_outlined,
              'Search Along Metro',
              _f.searchAlongMetro,
              () => setState(() => _f = _f.copyWith(searchAlongMetro: true)),
            ),
          ],
        ),
      ),
      if (!_f.searchAlongMetro) ...[
        const SizedBox(height: 12),
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              const Icon(Icons.search_rounded, size: 18, color: _kText3),
              const SizedBox(width: 8),
              const Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'Search up to 3 Locality or Landmark',
                    hintStyle: TextStyle(fontSize: 13, color: _kText3),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(
                  Icons.my_location_rounded,
                  size: 18,
                  color: _kGreen,
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );

  Widget _stToggle(
    IconData icon,
    String label,
    bool active,
    VoidCallback onTap,
  ) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      )
                    ]
                  : [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: active ? _kGreen : _kText3,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? _kText : _kText3,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  // ── Rent range ─────────────────────────────────────────────────────────────

  Widget _rentRangeSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _sectionTitle('Rent Range'),
      const SizedBox(height: 16),
      RangeSlider(
        values: RangeValues(_f.rentMin, _f.rentMax),
        min: 0,
        max: 1000000,
        divisions: 200,
        activeColor: _kGreen,
        inactiveColor: _kBorder,
        onChanged: (v) => setState(() {
          _f = _f.copyWith(rentMin: v.start, rentMax: v.end);
        }),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _rupee(_f.rentMin),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _kText2,
              ),
            ),
            Text(
              _f.rentMax >= 1000000
                  ? '₹10,00,000+'
                  : _rupee(_f.rentMax),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _kText2,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  // ── PG For ─────────────────────────────────────────────────────────────────

  Widget _pgForRow() => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      _pill('Male',   _f.pgFor == 'Boys',   () => _toggleSingle('pgFor', 'Boys')),
      _pill('Female', _f.pgFor == 'Girls',  () => _toggleSingle('pgFor', 'Girls')),
      _pill('Anyone', _f.pgFor == 'Anyone', () => _toggleSingle('pgFor', 'Anyone')),
    ],
  );

  void _toggleSingle(String field, String val) => setState(() {
        switch (field) {
          case 'pgFor':
            _f = _f.copyWith(pgFor: _f.pgFor == val ? '' : val);
            break;
          case 'preferredTenant':
            _f = _f.copyWith(
              preferredTenant: _f.preferredTenant == val ? '' : val,
            );
            break;
          case 'availability':
            _f = _f.copyWith(availability: _f.availability == val ? '' : val);
            break;
          case 'parking':
            _f = _f.copyWith(parking: _f.parking == val ? '' : val);
            break;
        }
      });

  // ── Room type (sharing) ────────────────────────────────────────────────────

  static const _kSharingOpts = [
    'Single room',
    'Double sharing',
    '3 Sharing',
    '4+ Sharing',
  ];

  static const _kSharingLabels = {
    'Single room'    : 'Single Room',
    'Double sharing' : 'Double Sharing',
    '3 Sharing'      : '3 Sharing',
    '4+ Sharing'     : '4+ Sharing',
  };

  static const _kSharingIcons = {
    'Single room'    : Icons.person_outlined,
    'Double sharing' : Icons.people_alt_outlined,
    '3 Sharing'      : Icons.groups_outlined,
    '4+ Sharing'     : Icons.groups_outlined,
  };

  Widget _roomTypeRow() => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: _kSharingOpts
        .map(
          (s) => _pill(
            _kSharingLabels[s]!,
            _f.sharingTypes.contains(s),
            () {
              final copy = List<String>.from(_f.sharingTypes);
              copy.contains(s) ? copy.remove(s) : copy.add(s);
              setState(() => _f = _f.copyWith(sharingTypes: copy));
            },
            icon: _kSharingIcons[s],
          ),
        )
        .toList(),
  );

  // ── Preferred tenant ───────────────────────────────────────────────────────

  Widget _preferredTenantRow() => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      _pill('Students', _f.preferredTenant == 'Students',
          () => _toggleSingle('preferredTenant', 'Students')),
      _pill('Working Professionals', _f.preferredTenant == 'Working Professionals',
          () => _toggleSingle('preferredTenant', 'Working Professionals')),
      _pill('Anyone', _f.preferredTenant == 'Anyone',
          () => _toggleSingle('preferredTenant', 'Anyone')),
    ],
  );

  // ── Availability ───────────────────────────────────────────────────────────

  Widget _availabilityRow() => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      _pill('Immediately', _f.availability == 'Immediately',
          () => _toggleSingle('availability', 'Immediately')),
      _pill('Within 15 days', _f.availability == 'Within 15 days',
          () => _toggleSingle('availability', 'Within 15 days')),
      _pill('Within 30 days', _f.availability == 'Within 30 days',
          () => _toggleSingle('availability', 'Within 30 days')),
    ],
  );

  // ── Parking + Food (2-column) ──────────────────────────────────────────────

  Widget _parkingFoodRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Parking'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _pill('Yes', _f.parking == 'Yes',
                    () => _toggleSingle('parking', 'Yes')),
                _pill('No', _f.parking == 'No',
                    () => _toggleSingle('parking', 'No')),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(width: 24),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Food Included'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _pill('Yes', _f.foodIncluded == true, () {
                  setState(() => _f = _f.copyWith(
                      foodIncluded: _f.foodIncluded == true
                          ? () => null
                          : () => true));
                }),
                _pill('No', _f.foodIncluded == false, () {
                  setState(() => _f = _f.copyWith(
                      foodIncluded: _f.foodIncluded == false
                          ? () => null
                          : () => false));
                }),
              ],
            ),
          ],
        ),
      ),
    ],
  );

  // ── Shared widgets ─────────────────────────────────────────────────────────

  Widget _pill(String label, bool active, VoidCallback onTap, {IconData? icon}) =>
      GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(
            horizontal: icon != null ? 12 : 16,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: active ? _kGreen : Colors.white,
            border: Border.all(
              color: active ? _kGreen : _kBorder,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: active ? Colors.white : _kText2),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : _kText2,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _sectionTitle(String t) => Text(
    t,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: _kText,
    ),
  );

  Widget _divider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 20),
    child: Divider(color: _kBorder, height: 1),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Static helper — apply PgFilterModel to a raw property list.
// Shared by FilterScreen (live count) and AllPropertiesScreen.
// ─────────────────────────────────────────────────────────────────────────────

List<dynamic> applyFilters(List<dynamic> all, PgFilterModel f) =>
    _applyFilters(all, f);

List<dynamic> _applyFilters(List<dynamic> raw, PgFilterModel f) {
  List<dynamic> list = List.from(raw);

  // ── City ────────────────────────────────────────────────────────────────
  if (f.city.isNotEmpty && f.city != 'All') {
    list = list.where((p) {
      final c = (p as Map)['city']?.toString().toLowerCase() ?? '';
      return c == f.city.toLowerCase();
    }).toList();
  }

  // ── Locality / search ────────────────────────────────────────────────────
  if (f.locality.isNotEmpty) {
    final q = f.locality.toLowerCase();
    list = list.where((p) {
      final m = p as Map;
      return (m['locality']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['landmark']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['street']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
  } else if (f.search.isNotEmpty) {
    final q = f.search.toLowerCase();
    list = list.where((p) {
      final m = p as Map;
      return (m['city']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['locality']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['landmark']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['propertyName']?.toString().toLowerCase().contains(q) ?? false) ||
          (m['street']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
  }

  // ── PG For (preferredTenant field) ───────────────────────────────────────
  if (f.pgFor.isNotEmpty && f.pgFor != 'Anyone') {
    final want = f.pgFor.toLowerCase(); // 'boys' | 'girls'
    list = list.where((p) {
      final raw = (p as Map)['preferredTenant'];
      final tenants = _parseJson(raw).map((e) => e.toString().toLowerCase()).toList();
      if (tenants.isEmpty) return true; // no preference → show for all
      return tenants.contains(want) ||
          tenants.contains('anyone') ||
          tenants.contains('any');
    }).toList();
  }

  // ── Room type / sharing ───────────────────────────────────────────────────
  if (f.sharingTypes.isNotEmpty) {
    list = list.where((p) {
      final rooms = _parseJson((p as Map)['roomType']);
      return rooms.any((r) {
        final sharing = (r as Map)['sharing']?.toString().toLowerCase() ?? '';
        return f.sharingTypes
            .any((s) => sharing.contains(s.toLowerCase().split(' ')[0]));
      });
    }).toList();
  }

  // ── Preferred tenant type (Students / Working Professionals) ─────────────
  if (f.preferredTenant.isNotEmpty && f.preferredTenant != 'Anyone') {
    final want = f.preferredTenant.toLowerCase();
    list = list.where((p) {
      final raw = _parseJson((p as Map)['preferredGuests'])
          .map((e) => e.toString().toLowerCase())
          .toList();
      if (raw.isEmpty) return true;
      return raw.contains(want) || raw.contains('anyone') || raw.contains('any');
    }).toList();
  }

  // ── Availability ─────────────────────────────────────────────────────────
  if (f.availability.isNotEmpty) {
    final want = f.availability.toLowerCase();
    list = list.where((p) {
      final raw = _parseJson((p as Map)['preferredGuests'])
          .map((e) => e.toString().toLowerCase())
          .join(' ');
      if (raw.isEmpty) return true;
      // 'Immediately' → raw must contain 'immediately'
      // 'Within 15 days' → raw contains '15'
      // 'Within 30 days' → raw contains '30' or '1 month'
      if (want == 'immediately') return raw.contains('immediately');
      if (want.contains('15')) return raw.contains('15') || raw.contains('immediately');
      if (want.contains('30')) return !raw.contains('later');
      return true;
    }).toList();
  }

  // ── Rent range ────────────────────────────────────────────────────────────
  list = list.where((p) {
    final rent = _minRent(p as Map);
    if (rent == null) return false;
    return rent >= f.rentMin && (f.rentMax >= 1000000 || rent <= f.rentMax);
  }).toList();

  // ── Parking ──────────────────────────────────────────────────────────────
  if (f.parking.isNotEmpty) {
    list = list.where((p) {
      final pk = (p as Map)['parking']?.toString().toLowerCase() ?? '';
      if (f.parking == 'Yes') return pk == 'yes' || pk == 'both';
      if (f.parking == 'No') return pk == 'no' || pk.isEmpty;
      return true;
    }).toList();
  }

  // ── Food included ─────────────────────────────────────────────────────────
  if (f.foodIncluded != null) {
    list = list.where((p) {
      final fi = (p as Map)['foodIncluded'];
      final included = fi == true || fi?.toString() == 'true';
      return f.foodIncluded! ? included : !included;
    }).toList();
  }

  // ── Sort ─────────────────────────────────────────────────────────────────
  list.sort((a, b) {
    final am = a as Map;
    final bm = b as Map;
    if (f.sortBy == 'newest' || f.sortBy == 'oldest') {
      final ad =
          DateTime.tryParse(am['createdAt']?.toString() ?? '') ?? DateTime(0);
      final bd =
          DateTime.tryParse(bm['createdAt']?.toString() ?? '') ?? DateTime(0);
      return f.sortBy == 'newest' ? bd.compareTo(ad) : ad.compareTo(bd);
    }
    final ar = _minRent(am) ?? 0;
    final br = _minRent(bm) ?? 0;
    return f.sortBy == 'price-low' ? ar.compareTo(br) : br.compareTo(ar);
  });

  return list;
}