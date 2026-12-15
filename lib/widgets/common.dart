import 'package:flutter/material.dart';

import '../models/report.dart';
import '../theme.dart';

class LoadingView extends StatelessWidget {
  final String message;
  const LoadingView({super.key, this.message = 'Loading...'});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(message, style: Theme.of(context).textTheme.bodyMedium),
          ]),
        ),
      );
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String message;
  const EmptyView({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.slate,
                    )),
          ]),
        ),
      );
}

class ErrorView extends StatelessWidget {
  final String message;
  const ErrorView({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.error_outline,
                size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
          ]),
        ),
      );
}

class _Pill extends StatelessWidget {
  final String text;
  final Color bg, fg, border;
  final bool dot;
  const _Pill(this.text, this.bg, this.fg, this.border, {this.dot = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (dot) ...[
            Container(
                width: 6,
                height: 6,
                decoration:
                    BoxDecoration(color: fg, shape: BoxShape.circle)),
            const SizedBox(width: 5),
          ],
          Text(text,
              style: TextStyle(
                  color: fg, fontWeight: FontWeight.w700, fontSize: 11)),
        ]),
      );
}

class TypeBadge extends StatelessWidget {
  final String type;
  const TypeBadge(this.type, {super.key});

  @override
  Widget build(BuildContext context) => type == ReportType.lost
      ? const _Pill('LOST', AppColors.lostBg, AppColors.lostFg,
          AppColors.lostBorder,
          dot: true)
      : const _Pill('FOUND', AppColors.foundBg, AppColors.foundFg,
          AppColors.foundBorder,
          dot: true);
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case ReportStatus.matched:
        return const _Pill('MATCHED', AppColors.matchedBg, AppColors.matchedFg,
            AppColors.matchedBorder);
      case ReportStatus.resolved:
        return const _Pill('RESOLVED', AppColors.resolvedBg,
            AppColors.resolvedFg, AppColors.resolvedBorder);
      default:
        return const _Pill(
            'OPEN', AppColors.openBg, AppColors.openFg, AppColors.openBorder);
    }
  }
}
