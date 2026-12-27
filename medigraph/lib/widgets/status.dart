import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/routes.dart';
import '../core/theme.dart';
import 'controls.dart';
import 'screen.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class EmptyRecords extends StatelessWidget {
  const EmptyRecords({super.key});
  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      children: [
        const Icon(
          Icons.folder_open_outlined,
          color: AppColors.violet,
          size: 48,
        ),
        const SizedBox(height: 8),
        const SectionTitle('Empty state'),
        const Text(
          'No records for this profile or date range.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Add document',
          onPressed: () => context.push(AppRoutes.addDocument),
        ),
      ],
    ),
  );
}

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key, required this.offline});
  final bool offline;
  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: offline ? 'No internet' : 'Upload failed',
    subtitle: offline
        ? 'Check your connection and try again'
        : 'Your document could not be uploaded',
    icon: offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
    back: true,
    children: [
      PrimaryButton(
        label: 'Try again',
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.addDocument);
          }
        },
      ),
    ],
  );
}
