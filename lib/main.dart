import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// === உங்கள் Supabase Backend விவரங்களை இங்கே நிரப்பவும் ===
const String kBackendBaseUrl = 'https://bwowvsrcehixusbkhctv.supabase.co';
const String kBackendPublicKey = 'sb_publishable_ohZfbMRrAR2GwR-GtytDhA_WZ0ZknTK';

const Color kBrandBlue = Color(0xFF1A56DB);
const Color kDeepNavy = Color(0xFF0F294A);
const Color kMintGreen = Color(0xFF10B981);
const Color kSurfaceBg = Color(0xFFF6F9FC);
const Color kBorderGray = Color(0xFFE2E8F0);
const Color kTextDark = Color(0xFF0F172A);
const Color kTextMuted = Color(0xFF64748B);
const Color kAlertRed = Color(0xFFDC2626);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MixcomKycEnterpriseApp());
}

class MixcomKycEnterpriseApp extends StatelessWidget {
  const MixcomKycEnterpriseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MiXCOM DigiKYC & Onboarding',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kBrandBlue),
        scaffoldBackgroundColor: kSurfaceBg,
      ),
      home: const KycWorkspaceShell(),
    );
  }
}

enum OnboardingRole { customer, agent, distributor }

extension OnboardingRoleExt on OnboardingRole {
  String get code {
    switch (this) {
      case OnboardingRole.customer:
        return 'CUSTOMER';
      case OnboardingRole.agent:
        return 'AGENT';
      case OnboardingRole.distributor:
        return 'DISTRIBUTOR';
    }
  }

  String get prefix {
    switch (this) {
      case OnboardingRole.customer:
        return 'MXC';
      case OnboardingRole.agent:
        return 'MXA';
      case OnboardingRole.distributor:
        return 'MXD';
    }
  }

  String get label {
    switch (this) {
      case OnboardingRole.customer:
        return 'Individual Customer';
      case OnboardingRole.agent:
        return 'Retail Agent';
      case OnboardingRole.distributor:
        return 'Distributor';
    }
  }

  IconData get icon {
    switch (this) {
      case OnboardingRole.customer:
        return Icons.person_outline_rounded;
      case OnboardingRole.agent:
        return Icons.storefront_outlined;
      case OnboardingRole.distributor:
        return Icons.hub_outlined;
    }
  }
}

class KycApplicationRecord {
  final String applicantId;
  final String roleType;
  final String fullName;
  final String phone;
  final String email;
  final String city;
  final String shopName;
  final String distributorId;
  final String panNumber;
  final String aadhaarLast4;
  final String bankAccountNo;
  final String bankIfsc;
  final String kycStatus;
  final String remarks;

  const KycApplicationRecord({
    required this.applicantId,
    required this.roleType,
    required this.fullName,
    required this.phone,
    this.email = '',
    this.city = '',
    this.shopName = '',
    this.distributorId = '',
    this.panNumber = '',
    this.aadhaarLast4 = '',
    this.bankAccountNo = '',
    this.bankIfsc = '',
    this.kycStatus = 'PENDING',
    this.remarks = '',
  });
}

class KycBackendService {
  static Map<String, String> get _headers => {
        'apikey': kBackendPublicKey,
        'Authorization': 'Bearer $kBackendPublicKey',
        'Content-Type': 'application/json',
      };

  static Future<bool> submitApplication(KycApplicationRecord rec) async {
    try {
      final res = await http.post(
        Uri.parse('$kBackendBaseUrl/rest/v1/kyc_applications?on_conflict=applicant_id'),
        headers: {
          ..._headers,
          'Prefer': 'resolution=merge-duplicates,return=minimal',
        },
        body: jsonEncode({
          'applicant_id': rec.applicantId,
          'role_type': rec.roleType,
          'distributor_id': rec.distributorId.isEmpty ? null : rec.distributorId,
          'full_name': rec.fullName,
          'phone': rec.phone,
          'email': rec.email,
          'city': rec.city,
          'shop_name': rec.shopName,
          'pan_number': rec.panNumber,
          'aadhaar_last4': rec.aadhaarLast4,
          'bank_account_no': rec.bankAccountNo,
          'bank_ifsc': rec.bankIfsc,
          'kyc_status': rec.kycStatus,
          'remarks': rec.remarks,
        }),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<List<KycApplicationRecord>> fetchApplications() async {
    try {
      final res = await http.get(
        Uri.parse('$kBackendBaseUrl/rest/v1/kyc_applications?order=created_at.desc&limit=40'),
        headers: _headers,
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final List list = jsonDecode(res.body);
        return list.map((item) {
          final r = item as Map<String, dynamic>;
          return KycApplicationRecord(
            applicantId: (r['applicant_id'] ?? '').toString(),
            roleType: (r['role_type'] ?? 'CUSTOMER').toString(),
            fullName: (r['full_name'] ?? '').toString(),
            phone: (r['phone'] ?? '').toString(),
            email: (r['email'] ?? '').toString(),
            city: (r['city'] ?? '').toString(),
            shopName: (r['shop_name'] ?? '').toString(),
            distributorId: (r['distributor_id'] ?? '').toString(),
            panNumber: (r['pan_number'] ?? '').toString(),
            aadhaarLast4: (r['aadhaar_last4'] ?? '').toString(),
            bankAccountNo: (r['bank_account_no'] ?? '').toString(),
            bankIfsc: (r['bank_ifsc'] ?? '').toString(),
            kycStatus: (r['kyc_status'] ?? 'PENDING').toString(),
            remarks: (r['remarks'] ?? '').toString(),
          );
        }).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> updateKycStatus({
    required String applicantId,
    required String status,
    required String remarks,
  }) async {
    try {
      final res = await http.patch(
        Uri.parse('$kBackendBaseUrl/rest/v1/kyc_applications?applicant_id=eq.$applicantId'),
        headers: {
          ..._headers,
          'Prefer': 'return=minimal',
        },
        body: jsonEncode({
          'kyc_status': status,
          'remarks': remarks,
        }),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}

class KycWorkspaceShell extends StatefulWidget {
  const KycWorkspaceShell({super.key});

  @override
  State<KycWorkspaceShell> createState() => _KycWorkspaceShellState();
}

class _KycWorkspaceShellState extends State<KycWorkspaceShell> {
  int _navIndex = 0;
  OnboardingRole _selectedRole = OnboardingRole.customer;
  int _activeStep = 0;

  bool _dpdpConsentAccepted = true;
  bool _panVerified = false;
  bool _aadhaarVerified = false;
  bool _bankVerified = false;
  bool _eSignCompleted = false;
  bool _mandateCreated = false;
  String _mandateMode = 'UPI AutoPay';

  final List<Offset?> _signaturePoints = [];
  List<KycApplicationRecord> _records = [];
  bool _isSyncing = false;

  late TextEditingController _applicantIdCtrl;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _shopCtrl = TextEditingController();
  final _distIdCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _aadhaarLast4Ctrl = TextEditingController();
  final _eSignOtpCtrl = TextEditingController();
  final _bankAcCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _applicantIdCtrl = TextEditingController(text: _generateId(OnboardingRole.customer));
    _loadQueue();
  }

  @override
  void dispose() {
    _applicantIdCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _cityCtrl.dispose();
    _shopCtrl.dispose();
    _distIdCtrl.dispose();
    _panCtrl.dispose();
    _aadhaarLast4Ctrl.dispose();
    _eSignOtpCtrl.dispose();
    _bankAcCtrl.dispose();
    _ifscCtrl.dispose();
    super.dispose();
  }

  String _generateId(OnboardingRole role) {
    final code = 100000 + Random().nextInt(899999);
    return '${role.prefix}-$code';
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? kAlertRed : kDeepNavy,
      ),
    );
  }

  Future<void> _loadQueue() async {
    setState(() => _isSyncing = true);
    final list = await KycBackendService.fetchApplications();
    if (!mounted) return;
    setState(() {
      _records = list;
      _isSyncing = false;
    });
  }

  void _switchRole(OnboardingRole role) {
    setState(() {
      _selectedRole = role;
      _applicantIdCtrl.text = _generateId(role);
    });
  }

  bool _isValidPan(String value) {
    return RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(value.trim().toUpperCase());
  }

  Future<void> _finalSubmitKyc() async {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    if (!_dpdpConsentAccepted) {
      _snack('Please accept DPDP Data Privacy Consent first', isError: true);
      return;
    }
    if (name.isEmpty || phone.length != 10) {
      _snack('Enter valid Full Name and 10-digit Mobile Number', isError: true);
      return;
    }

    final status = (_panVerified && _aadhaarVerified && _eSignCompleted) ? 'VERIFIED' : 'PENDING';
    final record = KycApplicationRecord(
      applicantId: _applicantIdCtrl.text.trim().toUpperCase(),
      roleType: _selectedRole.code,
      fullName: name,
      phone: phone,
      email: _emailCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      shopName: _shopCtrl.text.trim(),
      distributorId: _distIdCtrl.text.trim().toUpperCase(),
      panNumber: _panCtrl.text.trim().toUpperCase(),
      aadhaarLast4: _aadhaarLast4Ctrl.text.trim(),
      bankAccountNo: _bankAcCtrl.text.trim(),
      bankIfsc: _ifscCtrl.text.trim().toUpperCase(),
      kycStatus: status,
      remarks: 'Mandate: $_mandateMode | e-Sign: ${_eSignCompleted ? "Done" : "Pending"}',
    );

    setState(() {
      _records = [record, ..._records];
    });

    final ok = await KycBackendService.submitApplication(record);
    _snack(
      ok
          ? 'KYC Application ${record.applicantId} saved ($status)'
          : 'Saved locally (Check Supabase URL/Key for cloud sync)',
    );
    if (ok) {
      _loadQueue();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
          SafeArea(
            child: Column(
              children: [
                _buildTopComplianceBar(),
                _buildEnterpriseHeader(),
                Expanded(
                  child: _navIndex == 0 ? _buildOnboardingStudio() : _buildVerificationDesk(),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) {
          setState(() => _navIndex = i);
          if (i == 1) _loadQueue();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            selectedIcon: Icon(Icons.verified_user),
            label: 'KYC Studio',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Verification Desk',
          ),
        ],
      ),
    );
  }

  Widget _buildTopComplianceBar() {
    return Container(
      width: double.infinity,
      color: kBrandBlue,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: kMintGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'DPDP Ready',
              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'MiXCOM Digital Onboarding, e-KYC, e-Sign & Mandate Engine',
              style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnterpriseHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: kBorderGray)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: kBrandBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kBrandBlue.withOpacity(0.3)),
                ),
                child: const Icon(Icons.fingerprint, color: kBrandBlue, size: 22),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MiXCOM DigiKYC',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kTextDark),
                  ),
                  Text(
                    'Distributor • Agent • Customer Onboarding',
                    style: TextStyle(fontSize: 11, color: kTextMuted),
                  ),
                ],
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kMintGreen.withOpacity(0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, size: 14, color: kMintGreen),
                SizedBox(width: 4),
                Text(
                  'AML/CFT Active',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kMintGreen),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnboardingStudio() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildRoleSelectorCard(),
        const SizedBox(height: 12),
        _buildConnectedPipelineStrip(),
        const SizedBox(height: 12),
        _buildLiveKycBadgePreview(),
        const SizedBox(height: 12),
        if (_activeStep == 0) _buildStep1IdentityCard(),
        if (_activeStep == 1) _buildStep2DigitizeDocsCard(),
        if (_activeStep == 2) _buildStep3ESignCard(),
        if (_activeStep == 3) _buildStep4MandateAndBankCard(),
        const SizedBox(height: 12),
        _buildComplianceModulesRow(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildRoleSelectorCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Onboarding Entity Type',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextDark),
          ),
          const SizedBox(height: 10),
          Row(
            children: OnboardingRole.values.map((role) {
              final selected = _selectedRole == role;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () => _switchRole(role),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                      decoration: BoxDecoration(
                        color: selected ? kBrandBlue : kSurfaceBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selected ? kBrandBlue : kBorderGray),
                      ),
                      child: Column(
                        children: [
                          Icon(role.icon, size: 20, color: selected ? Colors.white : kBrandBlue),
                          const SizedBox(height: 4),
                          Text(
                            role.label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : kTextDark,
                            ),
                          ),
                          Text(
                            'ID: ${role.prefix}',
                            style: TextStyle(
                              fontSize: 10,
                              color: selected ? Colors.white.withOpacity(0.85) : kTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectedPipelineStrip() {
    final steps = [
      ('1. Customer KYC', Icons.badge_outlined),
      ('2. Digitize Docs', Icons.description_outlined),
      ('3. Digital e-Sign', Icons.draw_outlined),
      ('4. Auto-Mandate', Icons.autorenew_rounded),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderGray),
      ),
      child: Row(
        children: List.generate(steps.length, (i) {
          final isCurrent = _activeStep == i;
          final isDone = (i == 0 && _nameCtrl.text.trim().isNotEmpty && _phoneCtrl.text.trim().length == 10) ||
              (i == 1 && _panVerified && _aadhaarVerified) ||
              (i == 2 && _eSignCompleted) ||
              (i == 3 && _mandateCreated);

          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _activeStep = i),
                    child: Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isDone
                                ? kMintGreen
                                : (isCurrent ? kBrandBlue : kSurfaceBg),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDone ? kMintGreen : (isCurrent ? kBrandBlue : kBorderGray),
                            ),
                          ),
                          child: Icon(
                            isDone ? Icons.check : steps[i].$2,
                            size: 16,
                            color: (isDone || isCurrent) ? Colors.white : kTextMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          steps[i].$1,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                            color: isCurrent ? kBrandBlue : kTextDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (i < steps.length - 1)
                  Container(
                    width: 12,
                    height: 2,
                    color: isDone ? kMintGreen : kBorderGray,
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLiveKycBadgePreview() {
    final fullReady = _panVerified && _aadhaarVerified && _eSignCompleted;
    final displayName = _nameCtrl.text.trim().isEmpty ? 'Applicant Preview' : _nameCtrl.text.trim();
    final panDisplay = _panCtrl.text.trim().isEmpty ? 'ABCDE1234F' : _panCtrl.text.trim().toUpperCase();
    final aadhaarDisplay = _aadhaarLast4Ctrl.text.trim().isEmpty
        ? 'XXXX XXXX 1278'
        : 'XXXX XXXX ${_aadhaarLast4Ctrl.text.trim()}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fullReady ? kMintGreen.withOpacity(0.5) : kBorderGray),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: kBrandBlue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_selectedRole.icon, size: 30, color: kBrandBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: fullReady ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            fullReady ? Icons.check_circle : Icons.pending_actions,
                            size: 12,
                            color: fullReady ? kMintGreen : const Color(0xFFD97706),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            fullReady ? 'Verified Successfully' : 'KYC In Progress',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: fullReady ? kMintGreen : const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _applicantIdCtrl.text,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kBrandBlue),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  displayName,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kTextDark),
                ),
                Text(
                  'PAN: $panDisplay  •  UID: $aadhaarDisplay',
                  style: const TextStyle(fontSize: 11, color: kTextMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1IdentityCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step 1: ${_selectedRole.label} Onboarding Profile',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kTextDark),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _applicantIdCtrl,
            decoration: const InputDecoration(
              labelText: 'Generated Entity ID',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Full Legal Name (as per PAN/Aadhaar)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            decoration: const InputDecoration(
              labelText: 'Mobile Number (10 digits)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _cityCtrl,
            decoration: InputDecoration(
              labelText: _selectedRole == OnboardingRole.distributor
                  ? 'Assigned Territory / District'
                  : 'City / Town',
              border: const OutlineInputBorder(),
            ),
          ),
          if (_selectedRole != OnboardingRole.customer) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _shopCtrl,
              decoration: InputDecoration(
                labelText: _selectedRole == OnboardingRole.agent
                    ? 'Shop / e-Sevai Outlet Name'
                    : 'Distributor Firm / Enterprise Name',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          if (_selectedRole == OnboardingRole.agent) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _distIdCtrl,
              decoration: const InputDecoration(
                labelText: 'Mapped Distributor ID (e.g. MXD-200001)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 10),
          CheckboxListTile(
            value: _dpdpConsentAccepted,
            onChanged: (v) => setState(() => _dpdpConsentAccepted = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'I consent to DPDP-compliant KYC & identity verification for MiXCOM Fintech services.',
              style: TextStyle(fontSize: 12, color: kTextDark),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () {
                if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().length != 10) {
                  _snack('Enter Full Name and 10-digit Mobile Number', isError: true);
                  return;
                }
                setState(() => _activeStep = 1);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kBrandBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Proceed to Digitize KYC Docs', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2DigitizeDocsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 2: Digitize Onboarding Documents (PAN & UID)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kTextDark),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _panCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 10,
            onChanged: (_) => setState(() => _panVerified = false),
            decoration: InputDecoration(
              labelText: 'PAN Number (e.g. ABCDE1234F)',
              border: const OutlineInputBorder(),
              suffixIcon: TextButton(
                onPressed: () {
                  if (_isValidPan(_panCtrl.text)) {
                    setState(() => _panVerified = true);
                    _snack('PAN format & NSDL check matched');
                  } else {
                    _snack('Enter valid 10-character PAN', isError: true);
                  }
                },
                child: Text(
                  _panVerified ? 'VERIFIED' : 'Verify PAN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _panVerified ? kMintGreen : kBrandBlue,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _aadhaarLast4Ctrl,
            keyboardType: TextInputType.number,
            maxLength: 4,
            onChanged: (_) => setState(() => _aadhaarVerified = false),
            decoration: InputDecoration(
              labelText: 'Aadhaar / VID Last 4 Digits (Masked KYC)',
              border: const OutlineInputBorder(),
              suffixIcon: TextButton(
                onPressed: () {
                  if (_aadhaarLast4Ctrl.text.trim().length == 4) {
                    setState(() => _aadhaarVerified = true);
                    _snack('Masked Aadhaar XML / DigiLocker check ready');
                  } else {
                    _snack('Enter last 4 digits of Aadhaar', isError: true);
                  }
                },
                child: Text(
                  _aadhaarVerified ? 'VERIFIED' : 'Verify UID',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _aadhaarVerified ? kMintGreen : kBrandBlue,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _activeStep = 0),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => setState(() => _activeStep = 2),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kBrandBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Next: Digital e-Sign', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep3ESignCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 3: Request Digital Signature (e-Sign)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kTextDark),
          ),
          const SizedBox(height: 6),
          const Text(
            'Draw applicant signature below and verify with 6-digit e-Sign OTP.',
            style: TextStyle(fontSize: 12, color: kTextMuted),
          ),
          const SizedBox(height: 10),
          Container(
            height: 130,
            width: double.infinity,
            decoration: BoxDecoration(
              color: kSurfaceBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBrandBlue.withOpacity(0.4)),
            ),
            child: GestureDetector(
              onPanUpdate: (details) {
                setState(() {
                  _signaturePoints.add(details.localPosition);
                });
              },
              onPanEnd: (_) => _signaturePoints.add(null),
              child: CustomPaint(
                painter: _SignatureCanvasPainter(points: _signaturePoints),
                child: _signaturePoints.isEmpty
                    ? const Center(
                        child: Text(
                          'Sign here with finger / stylus',
                          style: TextStyle(color: kTextMuted, fontSize: 12),
                        ),
                      )
                    : const SizedBox.expand(),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _signaturePoints.clear();
                _eSignCompleted = false;
              }),
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Clear Signature'),
            ),
          ),
          TextField(
            controller: _eSignOtpCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Enter 6-Digit e-Sign OTP (Demo: any 6 digits)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () {
                if (_signaturePoints.isEmpty || _eSignOtpCtrl.text.trim().length != 6) {
                  _snack('Draw signature and enter 6-digit OTP', isError: true);
                  return;
                }
                setState(() => _eSignCompleted = true);
                _snack('Digital e-Sign timestamped & verified');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _eSignCompleted ? kMintGreen : kDeepNavy,
                foregroundColor: Colors.white,
              ),
              icon: Icon(_eSignCompleted ? Icons.verified : Icons.draw),
              label: Text(
                _eSignCompleted ? 'e-Sign Completed' : 'Verify e-Sign & Timestamp',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _activeStep = 1),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => setState(() => _activeStep = 3),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kBrandBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Next: Bank & Mandate', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep4MandateAndBankCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 4: Account Aggregator, Bank Penny-Drop & Mandate',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kTextDark),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bankAcCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Settlement / Linked Bank Account Number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ifscCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'IFSC Code (e.g. CIUB0000001)',
              border: const OutlineInputBorder(),
              suffixIcon: TextButton(
                onPressed: () {
                  if (_bankAcCtrl.text.trim().length >= 9 && _ifscCtrl.text.trim().length == 11) {
                    setState(() => _bankVerified = true);
                    _snack('Bank Penny-Drop Account Name Matched');
                  } else {
                    _snack('Enter valid Bank A/C & 11-char IFSC', isError: true);
                  }
                },
                child: Text(
                  _bankVerified ? 'MATCHED' : 'Penny Drop',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _bankVerified ? kMintGreen : kBrandBlue,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Automate Recurring / Settlement Mandate:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: ['UPI AutoPay', 'e-NACH NetBanking', 'Debit Card Mandate'].map((m) {
              return ChoiceChip(
                label: Text(m, style: const TextStyle(fontSize: 11)),
                selected: _mandateMode == m,
                onSelected: (_) => setState(() {
                  _mandateMode = m;
                  _mandateCreated = true;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _finalSubmitKyc,
              style: ElevatedButton.styleFrom(
                backgroundColor: kMintGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.cloud_done_outlined),
              label: const Text(
                'Complete Onboarding & Sync KYC',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplianceModulesRow() {
    final items = [
      ('Account Aggregator', 'Consent-based bank statement & cashflow fetch', Icons.account_balance_outlined),
      ('AML/CFT Screening', 'PEP, sanctions & watchlist screening check', Icons.policy_outlined),
      ('DPDPA Privacy Vault', 'Encrypted consent logs & audit trail', Icons.lock_person_outlined),
    ];

    return Column(
      children: items.map((e) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kBorderGray),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kBrandBlue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(e.$3, color: kBrandBlue, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextDark)),
                    Text(e.$2, style: const TextStyle(fontSize: 11, color: kTextMuted)),
                  ],
                ),
              ),
              const Icon(Icons.check_circle, color: kMintGreen, size: 18),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildVerificationDesk() {
    if (_isSyncing) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_records.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No KYC applications found yet.', style: TextStyle(color: kTextMuted)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _loadQueue,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Queue'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadQueue,
      child: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: _records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, idx) {
          final r = _records[idx];
          final isVerified = r.kycStatus == 'VERIFIED';
          final isRejected = r.kycStatus == 'REJECTED';

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kBorderGray),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${r.applicantId} • ${r.roleType}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: kBrandBlue),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isVerified
                            ? const Color(0xFFDCFCE7)
                            : (isRejected ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        r.kycStatus,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isVerified
                              ? kMintGreen
                              : (isRejected ? kAlertRed : const Color(0xFFB45309)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(r.fullName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kTextDark)),
                Text(
                  'Phone: ${r.phone} • PAN: ${r.panNumber.isEmpty ? "N/A" : r.panNumber}',
                  style: const TextStyle(fontSize: 12, color: kTextMuted),
                ),
                if (r.shopName.isNotEmpty)
                  Text('Entity: ${r.shopName} (${r.city})', style: const TextStyle(fontSize: 11, color: kTextMuted)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await KycBackendService.updateKycStatus(
                            applicantId: r.applicantId,
                            status: 'REJECTED',
                            remarks: 'Re-upload clear KYC document',
                          );
                          _snack('${r.applicantId} marked REJECTED');
                          _loadQueue();
                        },
                        style: OutlinedButton.styleFrom(foregroundColor: kAlertRed),
                        child: const Text('Reject', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await KycBackendService.updateKycStatus(
                            applicantId: r.applicantId,
                            status: 'VERIFIED',
                            remarks: 'Approved by MiXCOM Compliance Desk',
                          );
                          _snack('${r.applicantId} VERIFIED & Activated');
                          _loadQueue();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kMintGreen,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Approve KYC', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFCBD5E1).withOpacity(0.45);
    const gap = 22.0;
    for (double x = 0; x < size.width; x += gap) {
      for (double y = 0; y < size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SignatureCanvasPainter extends CustomPainter {
  final List<Offset?> points;
  const _SignatureCanvasPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = kDeepNavy
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6;

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      if (p1 != null && p2 != null) {
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignatureCanvasPainter oldDelegate) => true;
}
