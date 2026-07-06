import 'package:dart_ping/dart_ping.dart';
import 'package:flutter/material.dart';

class PingScreen extends StatefulWidget {
  const PingScreen({super.key});

  @override
  State<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends State<PingScreen> {
  final _hostController = TextEditingController();
  final _scrollController = ScrollController();
  final List<PingEvent> _events = [];

  Ping? _ping;
  RoundTripStats? _stats;
  double? _packetLoss;
  bool _running = false;

  bool get _canStart => !_running && _hostController.text.trim().isNotEmpty;

  void _start() {
    final host = _hostController.text.trim();
    if (host.isEmpty) return;

    setState(() {
      _events.clear();
      _stats = null;
      _packetLoss = null;
      _running = true;
    });

    final ping = Ping(host);
    _ping = ping;
    ping.stream.listen(
      (event) {
        if (!mounted) return;
        setState(() {
          _events.add(event);
          _stats = event.stats ?? _stats;
          if (event is PingSummary) {
            _packetLoss = event.packetLoss;
            _running = false;
          }
        });
        _scrollToBottom();
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _running = false);
      },
    );
  }

  Future<void> _stop() async {
    await _ping?.stop();
    if (!mounted) return;
    setState(() => _running = false);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _ping?.stop();
    _hostController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ping')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _hostController,
                    enabled: !_running,
                    decoration: const InputDecoration(
                      labelText: 'Host or IP',
                      hintText: 'google.com',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) {
                      if (_canStart) _start();
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: _running
                      ? _stop
                      : (_canStart ? _start : null),
                  child: Text(_running ? 'Stop' : 'Start'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SummaryBar(stats: _stats, packetLoss: _packetLoss),
            const SizedBox(height: 8),
            Expanded(
              child: _events.isEmpty
                  ? const Center(child: Text('No results yet'))
                  : ListView.builder(
                      controller: _scrollController,
                      itemCount: _events.length,
                      itemBuilder: (context, index) =>
                          _EventTile(event: _events[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.stats, required this.packetLoss});

  final RoundTripStats? stats;
  final double? packetLoss;

  static String _fmt(Duration? d) =>
      d == null ? '-' : '${(d.inMicroseconds / 1000).toStringAsFixed(1)} ms';

  @override
  Widget build(BuildContext context) {
    final stats = this.stats;
    if (stats == null) return const SizedBox.shrink();
    final loss = packetLoss;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Wrap(
          spacing: 24,
          runSpacing: 8,
          children: [
            _StatItem('min', _fmt(stats.min)),
            _StatItem('avg', _fmt(stats.avg)),
            _StatItem('max', _fmt(stats.max)),
            if (loss != null)
              _StatItem('loss', '${loss.toStringAsFixed(0)}%'),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final PingEvent event;

  @override
  Widget build(BuildContext context) {
    return switch (event) {
      PingResponse(:final seq, :final time, :final ttl, :final ip) =>
        ListTile(
          dense: true,
          leading: const Icon(Icons.check_circle, color: Colors.green),
          title: Text('seq=$seq  ${time?.inMilliseconds ?? '?'} ms  ttl=$ttl'),
          subtitle: ip != null ? Text(ip) : null,
        ),
      PingError(:final error, :final message, :final seq) => ListTile(
          dense: true,
          leading: const Icon(Icons.error, color: Colors.red),
          title: Text(
            seq != null
                ? 'seq=$seq  ${error.message}'
                : message ?? error.message,
          ),
        ),
      PingSummary(:final transmitted, :final received, :final packetLoss) =>
        ListTile(
          dense: true,
          leading: const Icon(Icons.flag, color: Colors.blueGrey),
          title: Text(
            'Summary: $transmitted sent, $received received, '
            '${packetLoss.toStringAsFixed(0)}% loss',
          ),
        ),
    };
  }
}
