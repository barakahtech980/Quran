import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/audio_controller.dart';

/// Mini player shown at the bottom of the reader while audio is active.
class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AudioController>();
    if (!a.isActive) return const SizedBox.shrink();
    final cur = a.current;
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 14, offset: const Offset(0, -3)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      cur == null ? '' : '${cur.surahEnglish}, Ayah ${cur.number}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      a.error ?? 'Mishary Alafasy',
                      style: TextStyle(color: cs.onPrimary.withOpacity(0.75), fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                color: Colors.white,
                icon: const Icon(Icons.skip_previous_rounded),
                onPressed: a.previous,
              ),
              a.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                      ),
                    )
                  : IconButton(
                      iconSize: 42,
                      color: AppTheme.goldLight,
                      icon: Icon(
                        a.isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                      ),
                      onPressed: a.togglePlay,
                    ),
              IconButton(
                color: Colors.white,
                icon: const Icon(Icons.skip_next_rounded),
                onPressed: a.next,
              ),
              IconButton(
                color: Colors.white70,
                icon: const Icon(Icons.close_rounded),
                onPressed: a.stop,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
