import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../services/auth_service.dart' show AuthException;
import '../../services/event_service.dart';
import '../../utils/event_categories.dart';
import '../../widgets/event_image.dart';
import '../../widgets/state_views.dart';
import 'event_detail_screen.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';

class ExploreScreen extends StatefulWidget {
  // true saat dibuka dari kolom cari di Beranda: keyboard langsung aktif.
  final bool fokusCari;

  // Kategori yang langsung terpilih, misalnya saat dibuka dari kartu kategori di Beranda.
  final String? kategoriAwal;

  const ExploreScreen({super.key, this.fokusCari = false, this.kategoriAwal});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String selectedCategory = 'Semua';

  List<String> get categories => ['Semua', ...eventCategoryNames];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';

  List<EventModel> events = [];
  bool _loading = true;
  String? _error;

  // Dimuat ulang diam-diam supaya daftar event selalu mutakhir.
  static const _jedaSegar = Duration(seconds: 20);
  Timer? _segarOtomatis;
  bool _sedangSegar = false;

  @override
  void initState() {
    super.initState();
    final awal = widget.kategoriAwal;
    if (awal != null && categories.contains(awal)) selectedCategory = awal;
    _loadEvents();
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
    daftarKategori.addListener(_kategoriBerubah);
    muatKategori();
    // ikon cari berubah warna saat kolom aktif
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
    if (widget.fokusCari) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  // Admin bisa menambah atau menghapus kategori; kalau yang terpilih sudah hilang, kembali ke Semua.
  void _kategoriBerubah() {
    if (!mounted) return;
    setState(() {
      if (!categories.contains(selectedCategory)) selectedCategory = 'Semua';
    });
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    daftarKategori.removeListener(_kategoriBerubah);
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // Pembaruan di latar: tanpa indikator memuat, galat diabaikan dan data lama tetap tampil.
  Future<void> _segarkanDiam() async {
    if (_sedangSegar || _loading || !mounted) return;
    _sedangSegar = true;
    try {
      final result = await EventService.getEvents();
      if (!mounted) return;
      setState(() {
        events = result;
        _error = null;
      });
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangSegar = false;
    }
  }

  Future<void> _loadEvents() async {
    try {
      final result = await EventService.getEvents();
      if (!mounted) return;
      setState(() {
        events = result;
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

  List<EventModel> get filteredEvents {
    final q = _query.trim().toLowerCase();

    final list = events.where((event) {
      final cocokKategori =
          selectedCategory == 'Semua' || event.kategori == selectedCategory;
      final cocokCari = q.isEmpty ||
          event.judul.toLowerCase().contains(q) ||
          event.lokasi.toLowerCase().contains(q) ||
          event.kategori.toLowerCase().contains(q) ||
          event.organizer.toLowerCase().contains(q);
      return cocokKategori && cocokCari;
    }).toList();

    // Event yang akan datang di atas (terdekat dulu), yang sudah lewat di bawah.
    list.sort((a, b) {
      if (a.isLewat != b.isLewat) return a.isLewat ? 1 : -1;
      return a.isLewat
          ? b.tanggal.compareTo(a.tanggal)
          : a.tanggal.compareTo(b.tanggal);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadEvents,
          child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jelajah',
                      style: AppText.pageTitle,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Temukan event menarik',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: _searchFocus.hasFocus
                            ? AppColors.primaryBlue
                            : AppColors.textHint,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocus,
                          textInputAction: TextInputAction.search,
                          onChanged: (value) => setState(() => _query = value),
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textDark,
                          ),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            filled: false,
                            // Garis kolom dimatikan, sudah ada kotak di luarnya.
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            hintText: 'Cari event, kategori, atau lokasi',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: AppColors.textHint,
                            ),
                          ),
                        ),
                      ),
                      if (_query.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          child: Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: AppColors.textHint,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Kategori',
                      style: AppText.title,
                    ),
                    Text(
                      '${filteredEvents.length} event',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: SizedBox(
                height: 45,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected =
                        selectedCategory == category;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedCategory = category;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : AppColors.divider,
                          ),
                        ),
                        child: Text(
                          category,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textBody,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      selectedCategory == 'Semua'
                          ? 'Semua Event'
                          : 'Event $selectedCategory',
                      style: AppText.title,
                    ),
                  ],
                ),
              ),
            ),

            if (_loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 70),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (_error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 70),
                  child: ErrorState(
                    message: _error!,
                    onRetry: () {
                      setState(() {
                        _loading = true;
                        _error = null;
                      });
                      _loadEvents();
                    },
                  ),
                ),
              )
            else if (filteredEvents.isEmpty)
              SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 70),
                      child: Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: AppColors.infoSoft,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Icon(
                              Icons.event_busy_outlined,
                              size: 40,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Event tidak ditemukan',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _query.trim().isEmpty
                                ? 'Coba pilih kategori lainnya.'
                                : 'Coba kata kunci lain.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
            else
              SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: 16,
                            ),
                            child: GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EventDetailScreen(event: filteredEvents[index]),
                                ),
                              ),
                              child: _eventCard(filteredEvents[index]),
                            ),
                          );
                        },
                        childCount: filteredEvents.length,
                      ),
                    ),
                  ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 20),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _eventCard(EventModel event) {
    return Container(
      height: 125,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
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
            child: EventImage(
              url: event.bannerUrl,
              kategori: event.kategori,
              width: 125,
              height: 125,
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.infoSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      event.isLewat
                          ? '${event.kategori} · Selesai'
                          : '${event.kategori} · ${event.labelTipe}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    event.judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.cardTitle,
                  ),

                  const SizedBox(height: 6),

                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          event.tanggalLabel,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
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
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          event.lokasi,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Text(
                        event.hargaRingkas,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: event.isGratis
                              ? AppColors.success
                              : AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.only(right: 10),
            child: Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textHint,
            ),
          ),
        ],
      ),
    );
  }
}