import 'package:material_ui/material_ui.dart';

/// Indeterminate progress: a short accent segment sweeping across a soft
/// track. Never a made-up percentage. Static under reduce-motion.
class IndeterminateBar extends StatefulWidget {
  final String semanticLabel;

  const IndeterminateBar({super.key, required this.semanticLabel});

  @override
  State<IndeterminateBar> createState() => _IndeterminateBarState();
}

class _IndeterminateBarState extends State<IndeterminateBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      label: widget.semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 6,
          child: ColoredBox(
            color: colorScheme.primaryContainer,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final segment = width * 0.3;
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_controller.value);
                    // -120% → 340% of the segment, as in the design.
                    final dx = segment * (-1.2 + 4.6 * t);
                    return Stack(
                      children: [
                        Positioned(
                          left: dx,
                          top: 0,
                          bottom: 0,
                          width: segment,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// A list of real processing steps: done (filled tick), in progress
/// (pulsing ring, bold) and to come (grey ring).
class ProgressSteps extends StatelessWidget {
  final List<String> steps;

  /// Index of the step in progress; `steps.length` means all done.
  final int current;

  const ProgressSteps({super.key, required this.steps, required this.current});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _StepRow(
            label: steps[i],
            state: i < current
                ? _StepState.done
                : i == current
                ? _StepState.now
                : _StepState.next,
          ),
        ],
      ],
    );
  }
}

enum _StepState { done, now, next }

class _StepRow extends StatelessWidget {
  final String label;
  final _StepState state;

  const _StepRow({required this.label, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final active = state != _StepState.next;
    final semantic = switch (state) {
      _StepState.done => 'fait',
      _StepState.now => 'en cours',
      _StepState.next => 'à venir',
    };

    return Semantics(
      label: '$label, $semantic',
      excludeSemantics: true,
      child: Row(
        children: [
          _Ring(state: state),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 15,
                fontWeight: state == _StepState.now
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: active
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatefulWidget {
  final _StepState state;

  const _Ring({required this.state});

  @override
  State<_Ring> createState() => _RingState();
}

class _RingState extends State<_Ring> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Ring oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final shouldPulse =
        widget.state == _StepState.now &&
        !MediaQuery.of(context).disableAnimations;
    if (shouldPulse && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!shouldPulse) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final done = widget.state == _StepState.done;
    final ring = widget.state == _StepState.next
        ? colorScheme.outline
        : colorScheme.primary;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        // 0 → 8 px halo and back, fading out.
        final t = Curves.easeInOut.transform(
          _pulse.value < 0.5 ? _pulse.value * 2 : (1 - _pulse.value) * 2,
        );
        return Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? colorScheme.primary : Colors.transparent,
            border: Border.all(color: ring, width: 2),
            boxShadow: widget.state == _StepState.now
                ? [
                    BoxShadow(
                      color: colorScheme.primary.withValues(
                        alpha: 0.45 * (1 - t),
                      ),
                      spreadRadius: 8 * t,
                    ),
                  ]
                : null,
          ),
          child: child,
        );
      },
      child: done
          ? Icon(Icons.check_rounded, size: 14, color: colorScheme.onPrimary)
          : null,
    );
  }
}
