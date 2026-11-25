import 'package:flutter/material.dart';
import '../../core/controllers/recitation_tadqiq_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ayah_model.dart';
import 'recitation_tadqiq_tab.dart';

enum HifzRangeMode { singleAyah, customRange }

class Mp3BottomBar extends StatefulWidget {
  final AyahModel selectedAyah;
  final List<AyahModel> activePlaylist;
  final HifzRangeMode rangeMode;
  final int rangeStartAyah;
  final int rangeEndAyah;
  final int maxAyahInSurah;
  final bool isPlaying;
  final double playbackSpeed;
  final bool showWajhanColors;
  final RecitationTadqiqController recitationController;
  final Function(HifzRangeMode) onChangeRangeMode;
  final Function(int newStart, int newEnd) onChangeCustomRange;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onStop;
  final Function(double) onChangeSpeed;
  final Function(bool) onToggleWajhanColors;
  final VoidCallback onCloseBar;

  const Mp3BottomBar({
    super.key,
    required this.selectedAyah,
    required this.activePlaylist,
    required this.rangeMode,
    required this.rangeStartAyah,
    required this.rangeEndAyah,
    required this.maxAyahInSurah,
    required this.isPlaying,
    required this.playbackSpeed,
    required this.showWajhanColors,
    required this.recitationController,
    required this.onChangeRangeMode,
    required this.onChangeCustomRange,
    required this.onTogglePlayPause,
    required this.onStop,
    required this.onChangeSpeed,
    required this.onToggleWajhanColors,
    required this.onCloseBar,
  });

  @override
  State<Mp3BottomBar> createState() => _Mp3BottomBarState();
}

class _Mp3BottomBarState extends State<Mp3BottomBar> {
  int _activeTab = 0;

  @override
  void didUpdateWidget(covariant Mp3BottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_activeTab == 1 &&
        (oldWidget.selectedAyah.key != widget.selectedAyah.key ||
            oldWidget.rangeMode != widget.rangeMode ||
            oldWidget.rangeStartAyah != widget.rangeStartAyah ||
            oldWidget.rangeEndAyah != widget.rangeEndAyah)) {
      widget.recitationController.startSession(widget.activePlaylist);
    }
  }

  Future<void> _switchTab(int index) async {
    if (_activeTab == index) return;
    setState(() => _activeTab = index);
    if (index == 1) {
      widget.onStop();
      await widget.recitationController.startSession(widget.activePlaylist);
    } else {
      await widget.recitationController.closeSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF1A202C) : const Color(0xFFFFFDF9);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: barBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(
            top: BorderSide(
                color: AppTheme.goldAccent.withValues(alpha: 0.5), width: 1.5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.selectedAyah.surahNameAr} — Verset ${widget.selectedAyah.ayahNumber}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _tabBtn('Écoute', Icons.headphones_rounded, _activeTab == 0,
                    () => _switchTab(0)),
                const SizedBox(width: 6),
                _tabBtn('Récitation & Tadqiq', Icons.mic_rounded,
                    _activeTab == 1, () => _switchTab(1)),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () async {
                    await widget.recitationController.closeSession();
                    widget.onCloseBar();
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                ChoiceChip(
                  label:
                      const Text('1 verset', style: TextStyle(fontSize: 11.5)),
                  selected: widget.rangeMode == HifzRangeMode.singleAyah,
                  onSelected: (_) =>
                      widget.onChangeRangeMode(HifzRangeMode.singleAyah),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Plage de versets',
                      style: TextStyle(fontSize: 11.5)),
                  selected: widget.rangeMode == HifzRangeMode.customRange,
                  onSelected: (_) =>
                      widget.onChangeRangeMode(HifzRangeMode.customRange),
                  visualDensity: VisualDensity.compact,
                ),
                const Spacer(),
                if (_activeTab == 0)
                  FilterChip(
                    label:
                        const Text('Wajhan', style: TextStyle(fontSize: 11)),
                    selected: widget.showWajhanColors,
                    onSelected: widget.onToggleWajhanColors,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (widget.rangeMode == HifzRangeMode.customRange) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _stepper(
                    'Du verset',
                    widget.rangeStartAyah,
                    widget.rangeStartAyah > 1
                        ? () => widget.onChangeCustomRange(
                            widget.rangeStartAyah - 1, widget.rangeEndAyah)
                        : null,
                    widget.rangeStartAyah < widget.maxAyahInSurah
                        ? () => widget.onChangeCustomRange(
                              widget.rangeStartAyah + 1,
                              widget.rangeEndAyah < widget.rangeStartAyah + 1
                                  ? widget.rangeStartAyah + 1
                                  : widget.rangeEndAyah,
                            )
                        : null,
                  ),
                  _stepper(
                    'Au verset',
                    widget.rangeEndAyah,
                    widget.rangeEndAyah > widget.rangeStartAyah
                        ? () => widget.onChangeCustomRange(
                            widget.rangeStartAyah, widget.rangeEndAyah - 1)
                        : null,
                    widget.rangeEndAyah < widget.maxAyahInSurah
                        ? () => widget.onChangeCustomRange(
                            widget.rangeStartAyah, widget.rangeEndAyah + 1)
                        : null,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            if (_activeTab == 0)
              _buildListenControls()
            else
              RecitationTadqiqTab(
                selectedAyah: widget.selectedAyah,
                controller: widget.recitationController,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildListenControls() {
    const speeds = <double>[0.75, 1.0, 1.25];
    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: widget.onTogglePlayPause,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.emeraldPrimary,
            foregroundColor: Colors.white,
          ),
          icon: Icon(
              widget.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
          label: Text(widget.isPlaying ? 'Pause' : 'Écouter Al-Husary'),
        ),
        IconButton(
          onPressed: widget.onStop,
          icon: const Icon(Icons.stop_circle_outlined, color: Colors.redAccent),
        ),
        const Spacer(),
        ...speeds.map((spd) => Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ChoiceChip(
                label: Text('${spd}x', style: const TextStyle(fontSize: 11)),
                selected: (widget.playbackSpeed - spd).abs() < 0.01,
                onSelected: (_) => widget.onChangeSpeed(spd),
                visualDensity: VisualDensity.compact,
              ),
            )),
      ],
    );
  }

  Widget _tabBtn(
      String label, IconData icon, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.emeraldPrimary
              : AppTheme.emeraldPrimary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 14,
                color: selected ? Colors.white : AppTheme.emeraldPrimary),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : AppTheme.emeraldPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepper(
      String label, int value, VoidCallback? onDec, VoidCallback? onInc) {
return Row(
mainAxisSize: MainAxisSize.min,
children: [
Text('$label : ', style: const TextStyle(fontSize: 11.5)),
IconButton(
icon: const Icon(Icons.remove_circle_outline, size: 18),
onPressed: onDec,
padding: EdgeInsets.zero,
constraints: const BoxConstraints(),
),
Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text('$value',
style: const TextStyle(fontWeight: FontWeight.bold)),
),
IconButton(
icon: const Icon(Icons.add_circle_outline, size: 18),
onPressed: onInc,
padding: EdgeInsets.zero,
constraints: const BoxConstraints(),
),
],
);
}
}