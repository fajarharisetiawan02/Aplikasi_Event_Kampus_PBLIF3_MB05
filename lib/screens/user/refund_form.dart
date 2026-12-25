import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/penarikan_model.dart';
import '../../models/ticket_model.dart';
import '../../services/auth_service.dart';
import '../../services/refund_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_input.dart';

// Formulir refund di lembar bawah. Menutup dengan true kalau pengajuan terkirim.
class FormRefund extends StatefulWidget {
  final TicketModel ticket;

  const FormRefund({super.key, required this.ticket});

  @override
  State<FormRefund> createState() => _FormRefundState();
}

class _FormRefundState extends State<FormRefund> {
  static const _daftarBank = [
    'BCA', 'BNI', 'BRI', 'Mandiri', 'BSI', 'CIMB Niaga', 'Permata', 'BTN', 'SeaBank', 'Jago',
    'GoPay', 'OVO', 'DANA', 'ShopeePay', 'LinkAja',
  ];

  final _kunci = GlobalKey<FormState>();
  final _rekening = TextEditingController();
  final _namaPemilik = TextEditingController();
  String? _bank;
  bool _kirim = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    // Nama pemilik rekening biasanya sama dengan nama akun.
    _namaPemilik.text = AuthService.currentUser?.nama ?? '';
  }

  @override
  void dispose() {
    _rekening.dispose();
    _namaPemilik.dispose();
    super.dispose();
  }

  Future<void> _kirimForm() async {
    if (!(_kunci.currentState?.validate() ?? false)) return;

    setState(() {
      _kirim = true;
      _galat = null;
    });

    try {
      await RefundService.ajukan(
        registrationId: widget.ticket.registrationId,
        bank: _bank!,
        nomorRekening: _rekening.text.trim(),
        atasNama: _namaPemilik.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _kirim = false;
        _galat = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bawah = MediaQuery.viewInsetsOf(context).bottom;
    final nominal = widget.ticket.payAmount ?? widget.ticket.totalHarga;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bawah),
      child: SingleChildScrollView(
        child: Form(
          key: _kunci,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Text('Ajukan refund', style: AppText.title),
              const SizedBox(height: 2),
              Text('Dana ${rupiahPenuh(nominal)} akan dikembalikan', style: AppText.small),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _bank,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: appInput(label: 'Bank atau e-wallet', icon: Icons.account_balance_outlined),
                items: [for (final b in _daftarBank) DropdownMenuItem(value: b, child: Text(b))],
                onChanged: (v) => setState(() => _bank = v),
                validator: (v) => v == null ? 'Pilih bank atau e-wallet tujuan' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _rekening,
                keyboardType: TextInputType.number,
                maxLength: 25,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: appInput(
                  label: 'Nomor rekening atau e-wallet',
                  icon: Icons.numbers_rounded,
                  sembunyikanCounter: true,
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'Isi nomor rekening';
                  if (t.length < 5) return 'Nomor terlalu pendek';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _namaPemilik,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: appInput(
                  label: 'Atas nama',
                  icon: Icons.person_outline_rounded,
                  sembunyikanCounter: true,
                ),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Isi nama pemilik rekening' : null,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.infoSoft, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primaryBlue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pastikan data rekening benar. Admin memeriksa lalu mentransfer dananya secara manual.',
                        style: TextStyle(fontSize: 12, color: AppColors.textBody),
                      ),
                    ),
                  ],
                ),
              ),
              if (_galat != null) ...[
                const SizedBox(height: 10),
                Text(_galat!, style: TextStyle(fontSize: 13, color: AppColors.danger)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _kirim ? null : _kirimForm,
                  child: _kirim
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Text('Ajukan refund', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
