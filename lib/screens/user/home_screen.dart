import 'dart:async';

import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import 'ticket_screen.dart';
import 'explore_screen.dart';
import 'profile_screen.dart';
import 'event_detail_screen.dart';
import '../../models/event_model.dart';
import '../../models/ticket_model.dart';
import '../../services/auth_service.dart' show AuthException;
import '../../services/event_service.dart';
import '../../services/ticket_service.dart';
import '../../utils/app_nav.dart';
import '../../utils/event_categories.dart';
import '../../widgets/event_image.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/state_views.dart';
import '../../widgets/notifikasi_widgets.dart';
import '../../models/notifikasi_model.dart';
import '../../utils/notifikasi_store.dart';
import 'notifikasi_screen.dart';
import '../../utils/app_text.dart';

class HomeScreen extends StatefulWidget {
  final String? userName;

  const HomeScreen({super.key, this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Dipakai sekali: membuka Jelajah dengan keyboard langsung aktif di kolom cari.
  bool _fokusCari = false;
  String? _kategoriAwal;

  List<Map<String, dynamic>> get categories => eventCategoryItems;

  List<EventModel> _events = [];
  bool _loading = true;

  // Tiket aktif yang eventnya hari ini atau besok, untuk kartu pengingat.
  List<TicketModel> _pengingat = [];

  // Daftar event dimuat ulang diam-diam supaya event baru atau yang berubah langsung tampil.
  static const _jedaSegar = Duration(seconds: 20);
  Timer? _segarOtomatis;
  bool _sedangSegar = false;
  String? _error;

  // Event yang belum lewat tanggalnya.
  List<EventModel> get _upcoming => _events.where((e) => !e.isLewat).toList();

  // Event Pilihan: yang paling dekat waktunya, maksimal 5.
  List<EventModel> get _pilihan {
    final list = _upcoming..sort((a, b) => a.tanggal.compareTo(b.tanggal));
    return list.take(5).toList();
  }

  // Event Terbaru: yang paling baru dibuat (id terbesar).
  List<EventModel> get _terbaru {
    final list = _upcoming..sort((a, b) => b.id.compareTo(a.id));
    return list;
  }

  @override
  void initState() {
    super.initState();
    AppNav.tabRequest.addListener(_onTabRequest);
    daftarKategori.addListener(_kategoriBerubah);
    muatKategori();
    NotifikasiStore.mulai();
    _loadEvents();
    _muatPengingat();
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
  }

  // Pengingat dihitung dari tiket yang sudah ada. Kalau gagal dimuat, kartunya tidak tampil.
  Future<void> _muatPengingat() async {
    try {
      final tiket = await TicketService.getMyTickets();
      if (!mounted) return;
      final daftar = tiket.where((t) => t.pengingat != null).toList()
        ..sort((a, b) => a.eventTanggal!.compareTo(b.eventTanggal!));
      setState(() => _pengingat = daftar.take(2).toList());
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    }
  }

  // Pembaruan di latar: tanpa indikator memuat, galat diabaikan dan data lama tetap tampil.
  Future<void> _segarkanDiam() async {
    if (_sedangSegar || _loading || !mounted) return;
    _sedangSegar = true;
    try {
      final events = await EventService.getEvents();
      if (!mounted) return;
      setState(() {
        _events = events;
        _error = null;
      });
      _muatPengingat();
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangSegar = false;
    }
  }

  void _bukaNotifikasi() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NotifikasiScreen(onNavigasi: _dariNotifikasi)),
    ).then((_) => NotifikasiStore.muat());
  }

  // Kabar soal tiket dan event yang dibatalkan membuka tab Tiket.
  bool _dariNotifikasi(Notifikasi n) {
    if (n.untukProfil) {
      AppNav.tabRequest.value = 3;
      return true;
    }
    if (!n.untukTiket) return false;
    AppNav.tabRequest.value = 2;
    return true;
  }

  void _kategoriBerubah() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppNav.tabRequest.removeListener(_onTabRequest);
    daftarKategori.removeListener(_kategoriBerubah);
    _segarOtomatis?.cancel();
    NotifikasiStore.berhenti();
    super.dispose();
  }

  void _onTabRequest() {
    final index = AppNav.tabRequest.value;
    if (index < 0) return;
    AppNav.tabRequest.value = -1;
    if (mounted) setState(() => _selectedIndex = index);
  }

  Future<void> _loadEvents() async {
    try {
      final events = await EventService.getEvents();
      if (!mounted) return;
      setState(() {
        _events = events;
        _error = null;
        _loading = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _openDetail(EventModel event) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EventDetailScreen(event: event)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Daftar halaman sesuai urutan bottom navigation.
    final fokusCari = _fokusCari;
    _fokusCari = false;
    final kategoriAwal = _kategoriAwal;
    _kategoriAwal = null;

    final List<Widget> pages = [
      _buildHomeContent(),
      ExploreScreen(fokusCari: fokusCari, kategoriAwal: kategoriAwal),
      const TicketScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(top: _selectedIndex != 0, child: pages[_selectedIndex]),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHomeContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 56,
              color: AppColors.iconSoft,
            ),
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _loadEvents();
              },
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    final pilihan = _pilihan;
    final terbaru = _terbaru;

    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _header()),

          if (_pengingat.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  children: [
                    for (var i = 0; i < _pengingat.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _kartuPengingat(_pengingat[i]),
                    ],
                  ],
                ),
              ),
            ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(
                    title: 'Kategori',
                    action: 'Lihat semua',
                    onTap: () {
                      setState(() {
                        _selectedIndex = 1;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 95,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final kategori = categories[index];
                        return _categoryItem(
                          kategori,
                          onTap: () => setState(() {
                            _kategoriAwal = kategori['name'] as String;
                            _selectedIndex = 1;
                          }),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (terbaru.isEmpty)
            SliverToBoxAdapter(child: _emptyEvents())
          else
            ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
              child: _sectionTitle(
                title: 'Event Pilihan',
                action: 'Lihat semua',
                onTap: () {
                  setState(() {
                    _selectedIndex = 1;
                  });
                },
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SizedBox(
                // Tinggi ikut ukuran huruf di HP, supaya teks kartu tidak meluber saat huruf diperbesar.
                height: 256 + (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0.0, 1.0).toDouble() * 80,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: pilihan.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () => _openDetail(pilihan[index]),
                      child: _eventCard(pilihan[index]),
                    );
                  },
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
              child: _sectionTitle(
                title: 'Event Terbaru',
                action: 'Lihat semua',
                onTap: () {
                  setState(() {
                    _selectedIndex = 1;
                  });
                },
              ),
            ),
          ),

          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: GestureDetector(
                  onTap: () => _openDetail(terbaru[index]),
                  child: _smallEventCard(terbaru[index]),
                ),
              );
            }, childCount: terbaru.length),
          ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  static Color get _warnaGratis => AppColors.success;

  // Kartu pengingat: "Besok: Seminar X, 08.00". Ketuk untuk membuka tab Tiket.
  Widget _kartuPengingat(TicketModel t) {
    final jam = t.eventTime == '-' ? '' : ', ${t.eventTime.length >= 5 ? t.eventTime.substring(0, 5) : t.eventTime}';
    final hariIni = t.pengingat == 'Hari ini';

    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = 2),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accentOrange.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.accentOrange.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.notifications_active_outlined, size: 20, color: AppColors.accentOrange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hariIni ? 'Event Anda hari ini' : 'Event Anda besok',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accentOrange),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${t.eventTitle}$jam',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.itemTitle,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final nama = (widget.userName ?? '').trim();
    final panggilan = nama.isEmpty ? 'Anda' : nama.split(' ').first;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 16,
        20,
        22,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.biruTua, AppColors.primaryBlue],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/logo_ikon.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $panggilan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Mau ikut event apa hari ini?',
                      style: TextStyle(fontSize: 12, color: AppColors.biruPucat),
                    ),
                  ],
                ),
              ),
              LencanaNotifikasi(
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    tooltip: 'Notifikasi',
                    onPressed: _bukaNotifikasi,
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () => setState(() {
              _fokusCari = true;
              _selectedIndex = 1;
            }),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: AppColors.textHint),
                  SizedBox(width: 10),
                  Text(
                    'Cari event, kategori, atau lokasi',
                    style: TextStyle(fontSize: 13, color: AppColors.textHint),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Penanda jenis event: Tiket / Daftar / Tim.
  Widget _tipeChip(EventModel event) {
    final label = event.labelTipe;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryBlue,
        ),
      ),
    );
  }

  Widget _emptyEvents() {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: EmptyState(
        icon: Icons.event_busy_outlined,
        title: 'Belum ada event yang bisa diikuti',
        subtitle: 'Event yang sudah disetujui dan masih berjalan akan muncul di sini.',
        action: TextButton(
          onPressed: () => setState(() => _selectedIndex = 1),
          child: const Text('Lihat semua event'),
        ),
      ),
    );
  }

  Widget _sectionTitle({
    required String title,
    required String action,
    required VoidCallback onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppText.title,
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryBlue,
            ),
          ),
        ),
      ],
    );
  }

  Widget _categoryItem(Map<String, dynamic> category, {required VoidCallback onTap}) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 82,
          child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              category['icon'],
              color: AppColors.primaryBlue,
              size: 22,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            category['name'],
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textBody,
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }

  Widget _eventCard(EventModel event) {
    final bool isGratis = event.isGratis;

    return Container(
      width: 290,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              EventImage(
                url: event.bannerUrl,
                kategori: event.kategori,
                height: 155,
                width: double.infinity,
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Row(
                  children: [
                    if (isGratis) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _warnaGratis,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'GRATIS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    _tipeChip(event),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.judul,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.cardTitle,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        event.tanggalLabel,
                        style: AppText.tiny,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      event.lokasi,
                      style: AppText.tiny,
                    ),
                    const Spacer(),
                    Text(
                      event.hargaRingkas,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isGratis
                            ? _warnaGratis
                            : AppColors.primaryBlue,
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

  Widget _smallEventCard(EventModel event) {
    final bool isGratis = event.isGratis;

    return Container(
      height: 105,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomLeft: Radius.circular(16),
            ),
            child: EventImage(url: event.bannerUrl,
                kategori: event.kategori, width: 105, height: 105),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    event.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.cardTitle,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    event.tanggalLabel,
                    style: AppText.tiny,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        event.hargaRingkas,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isGratis
                              ? _warnaGratis
                              : AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          event.labelTipe,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  static const _menu = <NavItemData>[
    NavItemData(Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    NavItemData(Icons.search_outlined, Icons.search_rounded, 'Jelajah'),
    NavItemData(Icons.confirmation_num_outlined, Icons.confirmation_num_rounded, 'Tiket'),
    NavItemData(Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  Widget _buildBottomNavigation() {
    return FloatingBottomNav(
      items: _menu,
      currentIndex: _selectedIndex,
      onTap: (i) => setState(() => _selectedIndex = i),
    );
  }
}
