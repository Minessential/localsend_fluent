import 'package:fluent_ui/fluent_ui.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/widget/device_bage.dart';
import 'package:localsend_isolates/model/device.dart';

/// Directional discovery diagnostics. An inbound request does not prove that the
/// peer's server is reachable in the other direction.
class DeviceChannels extends StatelessWidget {
  final Device device;
  final List<DeviceLog> logs;

  const DeviceChannels({required this.device, required this.logs});

  @override
  Widget build(BuildContext context) {
    final channels = device.channels.whereType<HttpChannel>().toList();
    final outgoing = channels.any((c) => c.outbound == ChannelOutbound.reachable)
        ? _DirectionState.works
        : channels.any((c) => c.outbound == ChannelOutbound.failed)
        ? _DirectionState.failed
        : _DirectionState.unknown;
    final incoming = channels.any((c) => c.inbound != null) ? _DirectionState.works : _DirectionState.unknown;
    final rightwards = Directionality.of(context) == TextDirection.ltr;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (channels.isNotEmpty)
            ListTile(
              title: const Text('HTTP'),
              subtitle: Row(
                children: [
                  Text(t.deviceDetailsPage.channels.you),
                  const SizedBox(width: 8),
                  Button(
                    key: const ValueKey('device_details.http_channels'),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => ContentDialog(
                        title: Text(t.deviceDetailsPage.channels.title),
                        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 650),
                        content: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [for (final channel in channels) _ChannelInfo(channel: channel, logs: logs)],
                          ),
                        ),
                        actions: [Button(onPressed: () => Navigator.of(context).pop(), child: Text(t.general.close))],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 10),
                          child: _DirectionArrow(
                            state: outgoing,
                            rightwards: rightwards,
                            label: '${t.deviceDetailsPage.channels.outgoing}: ${_outgoingLabel(outgoing)}',
                          ),
                        ),
                        const SizedBox(height: 2),
                        _DirectionArrow(
                          state: incoming,
                          rightwards: !rightwards,
                          label: '${t.deviceDetailsPage.channels.incoming}: ${_incomingLabel(incoming)}',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Text(device.alias, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
          for (final channel in device.channels.whereType<SignalingChannel>())
            ListTile(title: const Text('WebRTC'), subtitle: SelectableText(channel.signalingServer)),
        ],
      ),
    );
  }
}

class _ChannelInfo extends StatelessWidget {
  final HttpChannel channel;
  final List<DeviceLog> logs;

  const _ChannelInfo({required this.channel, required this.logs});

  String? get _failureReason {
    DeviceLog? latest;
    for (final log in logs) {
      if (log.event case DeviceLogOutboundFailed(channel: final failed)) {
        if (failed.host == channel.host && failed.port == channel.port && failed.https == channel.https) {
          if (latest == null || log.timestamp.isAfter(latest.timestamp)) latest = log;
        }
      }
    }
    return (latest?.event as DeviceLogOutboundFailed?)?.error;
  }

  @override
  Widget build(BuildContext context) {
    final outgoing = switch (channel.outbound) {
      ChannelOutbound.reachable => _DirectionState.works,
      ChannelOutbound.failed => _DirectionState.failed,
      ChannelOutbound.untested => _DirectionState.unknown,
    };
    final incoming = channel.inbound != null ? _DirectionState.works : _DirectionState.unknown;
    final reason = outgoing == _DirectionState.failed ? _failureReason : null;
    // Brackets keep scoped IPv6 addresses unambiguous and dialable.
    final host = channel.host.contains(':') ? '[${channel.host}]' : channel.host;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText('${channel.https ? 'HTTPS' : 'HTTP'} $host:${channel.port}'),
          ListTile(
            title: Text(t.deviceDetailsPage.channels.outgoing),
            trailing: _StatusBadge(label: _outgoingLabel(outgoing), state: outgoing),
          ),
          if (reason != null)
            InfoBar(title: Text(t.deviceDetailsPage.channels.failed), content: SelectableText(reason), severity: InfoBarSeverity.error),
          ListTile(
            title: Text(t.deviceDetailsPage.channels.incoming),
            trailing: _StatusBadge(label: _incomingLabel(incoming), state: incoming),
          ),
        ],
      ),
    );
  }
}

enum _DirectionState { works, unknown, failed }

String _outgoingLabel(_DirectionState state) => switch (state) {
  _DirectionState.works => t.deviceDetailsPage.channels.works,
  _DirectionState.unknown => t.deviceDetailsPage.channels.notTested,
  _DirectionState.failed => t.deviceDetailsPage.channels.failed,
};

String _incomingLabel(_DirectionState state) =>
    state == _DirectionState.works ? t.deviceDetailsPage.channels.works : t.deviceDetailsPage.channels.notSeen;

Color _statusColor(BuildContext context, _DirectionState state) {
  final theme = FluentTheme.of(context);
  return switch (state) {
    _DirectionState.works => theme.accentColor,
    _DirectionState.unknown => theme.resources.textFillColorSecondary,
    _DirectionState.failed => theme.resources.systemFillColorCritical,
  };
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final _DirectionState state;

  const _StatusBadge({required this.label, required this.state});

  @override
  Widget build(BuildContext context) {
    return DeviceBadge(
      label: label,
      backgroundColor: _statusColor(context, state).withValues(alpha: 0.12),
      foregroundColor: _statusColor(context, state),
    );
  }
}

class _DirectionArrow extends StatelessWidget {
  final _DirectionState state;
  final bool rightwards;
  final String label;

  const _DirectionArrow({required this.state, required this.rightwards, required this.label});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        label: label,
        child: CustomPaint(
          size: const Size(30, 12),
          painter: _ArrowPainter(state: state, rightwards: rightwards, color: _statusColor(context, state)),
        ),
      ),
    );
  }
}

/// Filled/bold means working, hollow means unknown, dashed means failed.
class _ArrowPainter extends CustomPainter {
  final _DirectionState state;
  final bool rightwards;
  final Color color;

  const _ArrowPainter({required this.state, required this.rightwards, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (!rightwards) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final bold = state == _DirectionState.works;
    final strokeWidth = bold ? 2.5 : 1.5;
    final y = size.height / 2;
    final headLength = size.height * 0.6;
    final headHalfHeight = size.height / 2 - (bold ? 0 : strokeWidth / 2);
    final headStart = size.width - headLength;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    if (state == _DirectionState.failed) {
      for (var x = 0.0; x < headStart; x += 5) {
        canvas.drawLine(Offset(x, y), Offset((x + 3).clamp(0.0, headStart), y), paint);
      }
    } else {
      canvas.drawLine(Offset(0, y), Offset(headStart, y), paint);
    }
    final head = Path()
      ..moveTo(headStart, y - headHalfHeight)
      ..lineTo(size.width - (bold ? 0 : strokeWidth / 2), y)
      ..lineTo(headStart, y + headHalfHeight)
      ..close();
    canvas.drawPath(head, bold ? (Paint()..color = color) : paint);
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => state != oldDelegate.state || rightwards != oldDelegate.rightwards || color != oldDelegate.color;
}
