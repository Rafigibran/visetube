import 'package:flutter/material.dart';

import '../theme.dart';

class ViseTubeWordmark extends StatelessWidget {
  const ViseTubeWordmark({super.key, this.fontSize = 20});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: fontSize * 1.55,
          height: fontSize * 1.1,
          decoration: BoxDecoration(
            color: ViseTubeTheme.brandRed,
            borderRadius: BorderRadius.circular(fontSize * 0.32),
          ),
          child: Icon(
            Icons.play_arrow_rounded,
            color: Colors.white,
            size: fontSize * 0.9,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          'ViseTube',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.6,
          ),
        ),
      ],
    );
  }
}

/// Chip pil di baris kategori. Bila dipilih, latar putih dan teks navy,
/// seperti referensi desain.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.leadingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: ViseTubeTheme.chipHeight,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? Colors.white : ViseTubeTheme.chipBackground,
          borderRadius: BorderRadius.circular(ViseTubeTheme.chipRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(
                leadingIcon,
                size: 17,
                color: selected
                    ? ViseTubeTheme.background
                    : ViseTubeTheme.textPrimary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? ViseTubeTheme.background
                    : ViseTubeTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChannelAvatar extends StatelessWidget {
  const ChannelAvatar({
    super.key,
    required this.name,
    required this.color,
    this.radius = 20,
  });

  final String name;
  final Color color;
  final double radius;

  String get _initials {
    final parts = name.split(' ').where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(
        _initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.7,
        ),
      ),
    );
  }
}

class GradientThumbnail extends StatelessWidget {
  const GradientThumbnail({
    super.key,
    required this.start,
    required this.end,
    required this.aspectRatio,
    this.durationLabel,
    this.showPlayIcon = true,
    this.child,
    this.thumbnailUrl,
    this.borderRadius = ViseTubeTheme.cardRadius,
  });

  final Color start;
  final Color end;
  final double aspectRatio;
  final String? durationLabel;
  final bool showPlayIcon;
  final Widget? child;
  final String? thumbnailUrl;
  final double borderRadius;

  bool get _hasThumbnail => thumbnailUrl != null && thumbnailUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[start, end],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Stack(
            children: [
              if (_hasThumbnail)
                Positioned.fill(
                  child: Image.network(
                    thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              if (showPlayIcon)
                const Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    color: Colors.white70,
                    size: 44,
                  ),
                ),
              ?child,
              if (durationLabel != null && durationLabel!.isNotEmpty)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      durationLabel!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationButton extends StatelessWidget {
  const NotificationButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: onPressed,
          icon: const Icon(Icons.notifications_none_rounded),
          tooltip: 'Notifikasi',
        ),
        Positioned(
          right: 4,
          top: 5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: ViseTubeTheme.badgeRed,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              '9+',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
