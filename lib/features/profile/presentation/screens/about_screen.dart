import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textNavy),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'About SevaNest',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textNavy,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),
              Image.asset(
                'assets/welcome/sevanest-perfect-logo.png',
                height: 48,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.shield_outlined,
                  size: 48,
                  color: AppColors.tealInk,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'SevaNest Worker App',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textNavy,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Version 1.0.0 (Build 1)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),

              // Description Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Introduction & Purpose',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textNavy,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'SevaNest empowers domestic service professionals with dignified work, transparent earnings, and verified household connections across India.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textBody,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Specifications Table Card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Column(
                  children: [
                    _AboutSpecRow(label: 'Platform', value: 'iOS / Cross-Platform'),
                    Divider(height: 1, indent: 16, endIndent: 16),
                    _AboutSpecRow(label: 'Release Date', value: 'November 2026'),
                    Divider(height: 1, indent: 16, endIndent: 16),
                    _AboutSpecRow(label: 'Latest Update', value: 'November 2026'),
                    Divider(height: 1, indent: 16, endIndent: 16),
                    _AboutSpecRow(label: 'Operational Hub', value: 'Hyderabad, Telangana'),
                    Divider(height: 1, indent: 16, endIndent: 16),
                    _AboutSpecRow(label: 'Safety Standard', value: '6-Point KYC Verification'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                '© 2026 SevaNest Technologies Inc. All rights reserved.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutSpecRow extends StatelessWidget {
  const _AboutSpecRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textNavy,
            ),
          ),
        ],
      ),
    );
  }
}
