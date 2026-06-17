import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/route_names.dart';
import '../../core/utils/enums.dart';
import '../../providers/auth_provider.dart';
import '../shared/widgets/primary_button.dart';

enum _Tab { client, lawyer }

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  _Tab _tab = _Tab.client;
  bool _verifying = false;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() {
      setState(() => _tab = _Tab.values[_tabCtrl.index]);
    });
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _tabCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final role = _tab == _Tab.client ? UserRole.client : UserRole.lawyer;
    final phone = _phoneCtrl.text.trim();

    setState(() => _verifying = true);

    await ref.read(authProvider.notifier).sendOtp(
      phone: phone,
      role: role,
    );
    if (!mounted) return;

    final auth = ref.read(authProvider);
    if (auth.error != null) {
      setState(() => _verifying = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(auth.error!), backgroundColor: AppColors.danger));
      return;
    }

    // Firebase already confirmed the number silently — authProvider.isLoggedIn
    // is true and the router will navigate away on its own. Nothing more to do.
    if (auth.isLoggedIn) return;

    // Firebase had to actually text a code. Give it a few seconds in case
    // auto-retrieval still confirms it silently in the background before
    // falling back to the manual entry screen.
    _fallbackTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      if (ref.read(authProvider).isLoggedIn) return; // confirmed in time
      setState(() => _verifying = false);
      context.push(
        RouteNames.otpVerify,
        extra: {
          'phone': phone,
          'role': role.name,
          'isLogin': true,
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isBusy = auth.isLoading || _verifying;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 40),
              Center(
                child: Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.navyButton,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.gavel_rounded, color: AppColors.gold, size: 36),
                ),
              ),
              const SizedBox(height: 24),
              Center(child: Text('LexConnect', style: AppTextStyles.heading1)),
              const SizedBox(height: 6),
              Center(
                child: Text('Your Legal Partner',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.slate500)),
              ),
              const SizedBox(height: 40),

              // Role tabs
              Container(
                decoration: BoxDecoration(
                  color: AppColors.slate100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  controller: _tabCtrl,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.navyButton,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: AppColors.white,
                  unselectedLabelColor: AppColors.slate500,
                  labelStyle: AppTextStyles.bodyMedium
                      .copyWith(fontWeight: FontWeight.w700),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: '  Client  '),
                    Tab(text: '  Lawyer  '),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              Text('Phone Number', style: AppTextStyles.heading4),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: InputDecoration(
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.slate100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('+91',
                        style: AppTextStyles.bodyMedium
                            .copyWith(fontWeight: FontWeight.w700)),
                  ),
                  hintText: '9876543210',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.length != 10) return 'Enter a valid 10-digit number';
                  return null;
                },
              ),
              const SizedBox(height: 28),

              GoldButton(
                label: isBusy ? 'Verifying number...' : 'Login',
                onPressed: isBusy ? null : _login,
              ),
              const SizedBox(height: 20),

              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text("Don't have an account? ",
                    style: AppTextStyles.bodySmall),
                GestureDetector(
                  onTap: () => context.push(
                    _tab == _Tab.client
                        ? RouteNames.clientRegister
                        : RouteNames.lawyerRegister,
                  ),
                  child: Text('Sign Up',
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.navyButton,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}