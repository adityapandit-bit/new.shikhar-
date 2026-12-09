import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../auth/session_controller.dart';

class WhiteboardScreen extends StatefulWidget {
  const WhiteboardScreen({super.key, required this.programmeId});

  final String programmeId;

  @override
  State<WhiteboardScreen> createState() => _WhiteboardScreenState();
}

class _WhiteboardScreenState extends State<WhiteboardScreen> {
  final List<WhiteboardStroke> _strokes = [];
  WhiteboardStroke? _activeStroke;
  List<WhiteboardDocument> _savedDocuments = [];
  Color _selectedColor = const Color(0xFF087F5B);
  double _strokeWidth = 4;
  bool _eraser = false;
  String? _documentId;
  String _title = 'Untitled whiteboard';

  static const _colors = [Color(0xFF087F5B), Color(0xFF111827), Color(0xFF2563EB), Color(0xFFD6455D), Color(0xFFF4A62A), Color(0xFF7C3AED)];

  String get _storageKey => 'shikhar_whiteboards_${context.read<SessionController>().profile?.id ?? 'teacher'}';

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null) return;
    final decoded = jsonDecode(raw) as List<dynamic>;
    if (!mounted) return;
    setState(() {
      _savedDocuments = decoded
          .map((item) => WhiteboardDocument.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
  }

  Future<void> _persistSaved() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(_savedDocuments.map((document) => document.toJson()).toList()));
  }

  void _startStroke(Offset position) {
    setState(() {
      _activeStroke = WhiteboardStroke(
        color: _selectedColor.toARGB32(),
        width: _eraser ? 26 : _strokeWidth,
        eraser: _eraser,
        points: [OffsetPoint(position.dx, position.dy)],
      );
    });
  }

  void _updateStroke(Offset position) {
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      _activeStroke = WhiteboardStroke(
        color: active.color,
        width: active.width,
        eraser: active.eraser,
        points: [...active.points, OffsetPoint(position.dx, position.dy)],
      );
    });
  }

  void _endStroke() {
    final active = _activeStroke;
    if (active == null) return;
    _strokes.add(active);
    _activeStroke = null;
    setState(() {});
  }

  void _undo() {
    setState(() {
      if (_activeStroke != null) {
        _activeStroke = null;
      } else if (_strokes.isNotEmpty) {
        _strokes.removeLast();
      }
    });
  }

  Future<void> _newBoard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start a new whiteboard?'),
        content: const Text('Save your current board first if you want to keep it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('New board')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _strokes.clear();
      _activeStroke = null;
      _documentId = null;
      _title = 'Untitled whiteboard';
    });
  }

  Future<void> _saveBoard() async {
    final title = await _askTitle(_title);
    if (title == null) return;
    final now = DateTime.now();
    final document = WhiteboardDocument(
      id: _documentId ?? '${now.microsecondsSinceEpoch}',
      title: title,
      programmeId: widget.programmeId,
      strokes: [..._strokes, if (_activeStroke != null) _activeStroke!],
      updatedAt: now,
    );
    setState(() {
      _documentId = document.id;
      _title = document.title;
      _savedDocuments.removeWhere((item) => item.id == document.id);
      _savedDocuments.insert(0, document);
    });
    await _persistSaved();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Whiteboard saved on this device.')));
    }
  }

  Future<String?> _askTitle(String initial) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Whiteboard title'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Algebra revision'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
  }

  void _openSaved() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: 420,
          child: Column(
            children: [
              ListTile(title: Text('Saved whiteboards', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900))),
              Expanded(
                child: _savedDocuments.isEmpty
                    ? const Center(child: Text('No saved whiteboards yet.'))
                    : ListView(
                        children: _savedDocuments
                            .map(
                              (document) => ListTile(
                                leading: const Icon(Icons.draw_outlined),
                                title: Text(document.title),
                                subtitle: Text('${document.strokes.length} strokes · ${document.updatedAt.day}/${document.updatedAt.month}/${document.updatedAt.year}'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    setState(() => _savedDocuments.removeWhere((item) => item.id == document.id));
                                    await _persistSaved();
                                  },
                                ),
                                onTap: () {
                                  setState(() {
                                    _documentId = document.id;
                                    _title = document.title;
                                    _strokes
                                      ..clear()
                                      ..addAll(document.strokes);
                                  });
                                  Navigator.pop(context);
                                },
                              ),
                            )
                            .toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(color: scheme.surface, border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ..._colors.map(
                (color) => GestureDetector(
                  onTap: () => setState(() {
                    _selectedColor = color;
                    _eraser = false;
                  }),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: _selectedColor == color && !_eraser ? scheme.onSurface : Colors.transparent, width: 2),
                    ),
                    child: _selectedColor == color && !_eraser ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton.filledTonal(
                tooltip: 'Eraser',
                onPressed: () => setState(() => _eraser = !_eraser),
                icon: Icon(_eraser ? Icons.cleaning_services : Icons.auto_fix_normal_outlined),
                style: IconButton.styleFrom(backgroundColor: _eraser ? scheme.primaryContainer : null),
              ),
              SizedBox(
                width: 120,
                child: Row(
                  children: [
                    const Icon(Icons.line_weight, size: 18),
                    Expanded(
                      child: Slider(value: _strokeWidth, min: 1, max: 14, onChanged: (value) => setState(() => _strokeWidth = value)),
                    ),
                  ],
                ),
              ),
              IconButton(tooltip: 'Undo', onPressed: _undo, icon: const Icon(Icons.undo)),
              IconButton(tooltip: 'New board', onPressed: _newBoard, icon: const Icon(Icons.note_add_outlined)),
              IconButton(tooltip: 'Saved boards', onPressed: _openSaved, icon: const Icon(Icons.folder_open_outlined)),
              FilledButton.icon(onPressed: _saveBoard, icon: const Icon(Icons.save_outlined), label: const Text('Save')),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                color: scheme.surface,
                child: LayoutBuilder(
                  builder: (context, constraints) => GestureDetector(
                    onPanStart: (details) => _startStroke(details.localPosition),
                    onPanUpdate: (details) => _updateStroke(details.localPosition),
                    onPanEnd: (_) => _endStroke(),
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _WhiteboardPainter(
                        strokes: [..._strokes, if (_activeStroke != null) _activeStroke!],
                        gridColor: scheme.outlineVariant.withValues(alpha: 0.45),
                        backgroundColor: scheme.surface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WhiteboardPainter extends CustomPainter {
  const _WhiteboardPainter({required this.strokes, required this.gridColor, required this.backgroundColor});

  final List<WhiteboardStroke> strokes;
  final Color gridColor;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.6;
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.eraser ? backgroundColor : Color(stroke.color)
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (stroke.points.length == 1) {
        final point = stroke.points.first;
        canvas.drawCircle(Offset(point.x, point.y), stroke.width / 2, paint..style = PaintingStyle.fill);
      } else {
        final path = Path()..moveTo(stroke.points.first.x, stroke.points.first.y);
        for (final point in stroke.points.skip(1)) {
          path.lineTo(point.x, point.y);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WhiteboardPainter oldDelegate) => oldDelegate.strokes != strokes || oldDelegate.gridColor != gridColor || oldDelegate.backgroundColor != backgroundColor;
}
