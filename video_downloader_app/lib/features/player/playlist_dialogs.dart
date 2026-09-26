import 'package:flutter/material.dart';

/// Stateful, persistence-aware dialog used for creating and renaming playlists.
class PlaylistNameDialog extends StatefulWidget {
  const PlaylistNameDialog({
    required this.initialName,
    required this.title,
    required this.nameLabel,
    required this.submitLabel,
    required this.cancelLabel,
    required this.requiredNameMessage,
    required this.operationFailureMessage,
    required this.onSubmit,
    super.key,
  });

  final String initialName;
  final String title;
  final String nameLabel;
  final String submitLabel;
  final String cancelLabel;
  final String requiredNameMessage;
  final String operationFailureMessage;
  final Future<void> Function(String trimmedName) onSubmit;

  @override
  State<PlaylistNameDialog> createState() => _PlaylistNameDialogState();
}

class _PlaylistNameDialogState extends State<PlaylistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  String? _error;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = widget.requiredNameMessage);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(name);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = widget.operationFailureMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        enabled: !_isSubmitting,
        decoration: InputDecoration(
          labelText: widget.nameLabel,
          errorText: _error,
        ),
        autofocus: true,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.submitLabel),
        ),
      ],
    );
  }
}

/// Confirmation dialog that keeps the action open until persistence succeeds.
class PlaylistConfirmDialog extends StatefulWidget {
  const PlaylistConfirmDialog({
    required this.title,
    required this.description,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.operationFailureMessage,
    required this.onConfirm,
    super.key,
  });

  final String title;
  final String description;
  final String confirmLabel;
  final String cancelLabel;
  final String operationFailureMessage;
  final Future<void> Function() onConfirm;

  @override
  State<PlaylistConfirmDialog> createState() => _PlaylistConfirmDialogState();
}

class _PlaylistConfirmDialogState extends State<PlaylistConfirmDialog> {
  bool _isSubmitting = false;
  String? _error;

  Future<void> _confirm() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await widget.onConfirm();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = widget.operationFailureMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.description),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _confirm,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
