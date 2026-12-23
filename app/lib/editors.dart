import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:macos_ui/macos_ui.dart';

class EditableLabel extends StatefulWidget {
  const EditableLabel({
    super.key,
    required this.text,
    required this.hint,
    required this.onSave,
    this.bold = false,
    this.chartLabel = false,
  });
  final String text, hint;
  final ValueChanged<String> onSave;
  final bool bold, chartLabel;
  @override
  State<EditableLabel> createState() => _EditableLabelState();
}

class _EditableLabelState extends State<EditableLabel> {
  final input = TextEditingController();
  final focus = FocusNode();
  bool editing = false;
  @override
  void initState() {
    super.initState();
    focus.addListener(_focusChanged);
  }

  void _focusChanged() {
    if (!focus.hasFocus && editing) finish(true);
  }

  void finish(bool save) {
    if (!editing) return;
    setState(() => editing = false);
    if (save &&
        input.text.trim().isNotEmpty &&
        input.text.trim() != widget.text) {
      widget.onSave(input.text);
    }
  }

  void begin() {
    input.text = widget.text;
    input.selection = TextSelection(
      baseOffset: 0,
      extentOffset: input.text.length,
    );
    setState(() => editing = true);
  }

  @override
  void dispose() {
    focus.removeListener(_focusChanged);
    focus.dispose();
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (editing) {
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () => finish(false),
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: MacosTextField(
            controller: input,
            focusNode: focus,
            autofocus: true,
            autocorrect: false,
            onEditingComplete: () => finish(true),
          ),
        ),
      );
    }
    return MacosTooltip(
      message: widget.chartLabel
          ? '${widget.text} — ${widget.hint}'
          : widget.hint,
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: begin,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              widget.text,
              maxLines: widget.chartLabel ? 3 : 1,
              textAlign: widget.chartLabel ? TextAlign.center : TextAlign.start,
              overflow: TextOverflow.ellipsis,
              style: widget.bold
                  ? const TextStyle(fontWeight: FontWeight.bold)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

Future<Color?> pickSeriesColor(BuildContext context, Color initial) =>
    showMacosAlertDialog<Color>(
      barrierLabel: 'Dismiss color picker',
      context: context,
      barrierDismissible: true,
      builder: (_) => _ColorPicker(initial),
    );

class _ColorPicker extends StatefulWidget {
  const _ColorPicker(this.initial);
  final Color initial;
  @override
  State<_ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<_ColorPicker> {
  static const palette = [
    0xff007aff,
    0xff5856d6,
    0xffaf52de,
    0xffff2d55,
    0xffff3b30,
    0xffff9500,
    0xffffcc00,
    0xff34c759,
    0xff00897b,
    0xff32ade6,
    0xff8e8e93,
    0xff242426,
  ];
  late final hex = TextEditingController(
    text: widget.initial
        .toARGB32()
        .toRadixString(16)
        .substring(2)
        .toUpperCase(),
  );
  @override
  void dispose() {
    hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = hex.text.trim().replaceFirst(RegExp(r'^#'), '');
    final valid = RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(code);
    final color = valid ? Color(0xff000000 | int.parse(code, radix: 16)) : null;
    void apply() {
      if (color != null) Navigator.pop(context, color);
    }

    final theme = MacosTheme.of(context);
    return Center(
      child: Container(
        width: 264,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.canvasColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: DefaultTextStyle(
          style: theme.typography.body,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Series Color', style: theme.typography.headline),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final value in palette)
                    MacosIconButton(
                      semanticLabel: '#${value.toRadixString(16).substring(2)}',
                      padding: EdgeInsets.zero,
                      icon: Container(
                        width: 29,
                        height: 29,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(value),
                        ),
                        child: color == Color(value)
                            ? const MacosIcon(
                                CupertinoIcons.checkmark,
                                color: Color(0xffffffff),
                                size: 16,
                              )
                            : null,
                      ),
                      onPressed: () => setState(
                        () => hex.text = value
                            .toRadixString(16)
                            .substring(2)
                            .toUpperCase(),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MacosTextField(
                      controller: hex,
                      placeholder: 'RRGGBB',
                      prefix: const Text(' # '),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => apply(),
                    ),
                  ),
                ],
              ),
              if (!valid) const Text('Enter six hex digits.'),

              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PushButton(
                    controlSize: ControlSize.large,
                    secondary: true,
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  PushButton(
                    controlSize: ControlSize.large,
                    onPressed: valid ? apply : null,
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
