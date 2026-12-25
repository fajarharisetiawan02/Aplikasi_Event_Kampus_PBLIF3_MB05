import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/ticket_model.dart';
import '../../services/ticket_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_nav.dart';
import 'ticket_detail_screen.dart';
import '../../widgets/event_image.dart';
import '../../widgets/detail_parts.dart';
import '../../widgets/state_views.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';

class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<TicketModel>> _futureTickets;

  // Daftar diperbarui otomatis di latar. Data terakhir dipakai sebagai nilai awal
  // supaya layar tidak berkedip saat memuat ulang.
  static const _jedaSegar = Duration(seconds: 8);
  Timer? _timer;
  List<TicketModel>? _terakhir;
  bool _sedangMuat = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _futureTickets = TicketService.getMyTickets();
    _timer = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
  }

  // Beri tahu peserta kalau tiketnya baru dipindai.
  Future<void> _segarkanDiam() async {
    if (_sedangMuat || !mounted) return;
    _sedangMuat = true;
    try {
      final baru = await TicketService.getMyTickets();
      if (!mounted) return;
      final lama = {for (final t in _terakhir ?? <TicketModel>[]) t.registrationId: t.status};
      final hadirBaru = baru.where((t) =>
          t.status == TicketStatus.digunakan && lama[t.registrationId] != null && lama[t.registrationId] != TicketStatus.digunakan);
      _terakhir = baru;
      setState(() {
        _futureTickets = Future.value(baru);
      });
      for (final t in hadirBaru) {
        tampilPesan(context, 'Kehadiran di ${t.eventTitle} sudah tercatat');
      }
    } catch (_) {
      // Coba lagi pada putaran berikutnya.
    } finally {
      _sedangMuat = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _muatUlang() {
    setState(() => _futureTickets = TicketService.getMyTickets());
  }

  Future<void> _refresh() async {
    final data = TicketService.getMyTickets();
    setState(() => _futureTickets = data);
    try {
      await data;
    } catch (_) {}
  }

  String _jam(String waktu) => waktu.length >= 5 ? waktu.substring(0, 5) : waktu;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tiket Saya', style: AppText.pageTitle),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(color: AppColors.primaryBlue, borderRadius: BorderRadius.circular(12)),
            indicatorSize: TabBarIndicatorSize.tab,
            indicatorPadding: const EdgeInsets.all(4),
            labelColor: Colors.white,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            dividerColor: Colors.transparent,
            tabs: const [Tab(text: 'Aktif'), Tab(text: 'Riwayat')],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<TicketModel>>(
            future: _futureTickets,
            initialData: _terakhir,
            builder: (context, snapshot) {
              if (snapshot.hasData) _terakhir = snapshot.data;
              if (snapshot.connectionState == ConnectionState.waiting && snapshot.data == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ErrorState(message: 'Tiket belum bisa dimuat', onRetry: _muatUlang);
              }

              final allTickets = snapshot.data ?? [];
              bool isActive(TicketModel t) => t.status == TicketStatus.aktif || t.status == TicketStatus.menunggu;
              final activeTickets = allTickets.where(isActive).toList();
              final historyTickets = allTickets.where((t) => !isActive(t)).toList();

              return TabBarView(
                controller: _tabController,
                children: [
                  _buildTicketList(activeTickets, emptyText: 'Belum ada tiket aktif', cariEvent: true),
                  _buildTicketList(historyTickets, emptyText: 'Belum ada riwayat tiket'),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTicketList(List<TicketModel> tickets, {required String emptyText, bool cariEvent = false}) {
    if (tickets.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.confirmation_number_outlined,
                title: emptyText,
                subtitle: cariEvent ? 'Daftar ke event untuk mendapatkan tiket.' : null,
                action: cariEvent
                    ? TextButton(
                        onPressed: () => AppNav.tabRequest.value = 1,
                        child: const Text('Jelajahi event'),
                      )
                    : null,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: tickets.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _ticketCard(tickets[index]),
      ),
    );
  }

  Widget _ticketCard(TicketModel ticket) {
    final isActive = ticket.status == TicketStatus.aktif;
    final isWaiting = ticket.status == TicketStatus.menunggu;
    final badgeColor = isActive
        ? AppColors.primaryBlue
        : isWaiting
            ? AppColors.accentOrange
            : AppColors.textMuted;

    return GestureDetector(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => TicketDetailScreen(ticket: ticket)));
        if (mounted) setState(() => _futureTickets = TicketService.getMyTickets());
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
              child: EventImage(url: ticket.eventImage, kategori: ticket.eventKategori, width: 90, height: 100),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ticket.eventTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: AppText.cardTitle),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            ticket.eventTime == '-' ? ticket.eventDate : '${ticket.eventDate} · ${_jam(ticket.eventTime)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.tiny,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(ticket.eventLocation, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: AppText.tiny),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (isWaiting && ticket.expiresAt != null) ...[
                      Text(
                        'Bayar sebelum ${ticket.expiresAt!.hour.toString().padLeft(2, '0')}:${ticket.expiresAt!.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.accentOrange),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          label: ticket.statusLabel,
                          textColor: badgeColor,
                          bgColor: badgeColor.withValues(alpha: 0.12),
                        ),
                        if (ticket.pengingat != null)
                          StatusBadge(
                            label: ticket.pengingat!,
                            textColor: AppColors.accentOrange,
                            bgColor: AppColors.accentOrange.withValues(alpha: 0.12),
                          ),
                        if (ticket.jenis != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              ticket.jenis!,
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.chevron_right_rounded, color: AppColors.textHint)),
          ],
        ),
      ),
    );
  }
}