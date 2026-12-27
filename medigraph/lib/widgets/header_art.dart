import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme.dart';
import 'motion.dart';
import 'visuals.dart';

enum HeaderArt {
  icon,
  knowledgeGraph,
  trendChart,
  scanningReport,
  voiceWaveform,
  progressRing,
}

/// Decorative SVGs for page headers. The original Welcome layers are separate.
class HeaderArtwork extends StatelessWidget {
  const HeaderArtwork({super.key, required this.art, required this.icon});
  final HeaderArt art;
  final IconData icon;

  static final _badges = <IconData, String>{
    Icons.person_outline: 'sign_in',
    Icons.pin_outlined: 'code',
    Icons.upload_file_rounded: 'add_document',
    Icons.folder_outlined: 'documents',
    Icons.fact_check_outlined: 'source',
    Icons.medical_services_outlined: 'visit',
    Icons.people_alt_rounded: 'family',
    Icons.person_add_alt_1_rounded: 'member',
    Icons.health_and_safety_outlined: 'insurance',
    Icons.emergency_outlined: 'emergency',
    Icons.settings_outlined: 'settings',
    Icons.checklist_rounded: 'reminders',
    Icons.mic_rounded: 'voice',
    Icons.mic_off_rounded: 'mic_off',
    Icons.wifi_off_rounded: 'offline',
    Icons.error_outline_rounded: 'error',
    Icons.delete_outline: 'delete',
    Icons.query_stats_rounded: 'compare',
    Icons.show_chart_rounded: 'compare',
  };

  String get _name => switch (art) {
    HeaderArt.icon => _badges[icon] ?? 'default',
    HeaderArt.knowledgeGraph => 'knowledge_graph',
    HeaderArt.trendChart => 'trend_chart',
    HeaderArt.scanningReport => 'scanning_report',
    HeaderArt.voiceWaveform => 'voice_waveform',
    HeaderArt.progressRing => 'progress_ring',
  };

  @override
  Widget build(BuildContext context) {
    final image = SvgPicture.asset('assets/illustrations/headers/$_name.svg');
    return ExcludeSemantics(
      child: SizedBox(
        width: 160,
        height: 96,
        child: switch (art) {
          HeaderArt.icon => MotionLoop(
            duration: AppMotion.pulse,
            builder: (context, progress) => Transform.scale(
              scale: 1 + .035 * (1 - (2 * progress - 1).abs()),
              child: image,
            ),
          ),
          HeaderArt.scanningReport => Stack(
            alignment: Alignment.center,
            children: [
              image,
              const FractionallySizedBox(
                widthFactor: .30,
                heightFactor: .80,
                child: ScanLine(child: SizedBox.expand()),
              ),
            ],
          ),
          HeaderArt.voiceWaveform => MotionLoop(
            duration: AppMotion.waveform,
            builder: (context, progress) => Transform.scale(
              scaleY: .85 + .15 * (1 - (2 * progress - 1).abs()),
              child: image,
            ),
          ),
          _ => image,
        },
      ),
    );
  }
}
