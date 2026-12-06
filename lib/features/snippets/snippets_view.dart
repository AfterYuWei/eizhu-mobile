import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';

/// 片段页（独立路由，自首页标题栏「片段」按钮进入）。
class SnippetsView extends ConsumerWidget {
  const SnippetsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snippets =
        ref.watch(snippetsProvider).asData?.value ?? const <SnippetEntity>[];
    return Scaffold(
      appBar: AppBar(title: const Text('片段')),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-snippets',
        onPressed: () => _edit(context, ref, emptySnippet),
        tooltip: '新片段',
        child: const Icon(LucideIcons.plus),
      ),
      body: snippets.isEmpty
          ? EzEmptyState(
              icon: LucideIcons.squareTerminal,
              title: '暂无片段',
              message: '保存常用命令，在任意会话中一键发送',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                  EizhuTokens.spaceMd, 4, EizhuTokens.spaceMd, 88),
              itemCount: snippets.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EizhuTokens.spaceXs),
              itemBuilder: (context, index) {
                final s = snippets[index];
                return EzPanel(
                  padding: EdgeInsets.zero,
                  child: EzListRow(
                    icon: LucideIcons.squareTerminal,
                    title: s.name,
                    subtitle: s.content,
                    subtitleMono: true,
                    trailing: s.isGlobal
                        ? EzStatusPill('全局', color: EizhuPalette.of(context).accent)
                        : null,
                    onTap: () => _edit(context, ref, s),
                    borderRadius: const BorderRadius.all(
                        Radius.circular(EizhuTokens.radiusLg)),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, SnippetEntity snippet) async {
    await ezShowSheet(
      context: context,
      title: snippet.id.isEmpty ? '新片段' : '编辑片段',
      titleAction: snippet.id.isEmpty
          ? null
          : _SnippetSheetDelete(snippet: snippet),
      builder: (_) => _SnippetEditSheet(snippet: snippet),
    );
  }
}

class _SnippetSheetDelete extends ConsumerWidget {
  final SnippetEntity snippet;

  const _SnippetSheetDelete({required this.snippet});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: Icon(LucideIcons.trash2, size: 17, color: EizhuExt.of(context).red),
      onPressed: () async {
        final confirmed = await ezConfirmDialog(
          context,
          title: '删除片段',
          message: '确定删除该片段？',
          confirmLabel: '删除',
          danger: true,
        );
        if (confirmed && context.mounted) {
          await ItemMutations.deleteSnippet(ref, snippet);
          if (context.mounted) Navigator.of(context).pop();
        }
      },
    );
  }
}

class _SnippetEditSheet extends ConsumerStatefulWidget {
  final SnippetEntity snippet;

  const _SnippetEditSheet({required this.snippet});

  @override
  ConsumerState<_SnippetEditSheet> createState() => _SnippetEditSheetState();
}

class _SnippetEditSheetState extends ConsumerState<_SnippetEditSheet> {
  late final TextEditingController _name;
  late final TextEditingController _content;
  late final TextEditingController _description;
  late bool _isGlobal;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.snippet.name);
    _content = TextEditingController(text: widget.snippet.content);
    _description = TextEditingController(text: widget.snippet.description);
    _isGlobal = widget.snippet.isGlobal;
  }

  @override
  void dispose() {
    _name.dispose();
    _content.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final content = _content.text;
    if (name.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('名称和内容不能为空')));
      return;
    }
    setState(() => _busy = true);
    try {
      await ItemMutations.saveSnippet(
        ref,
        widget.snippet,
        name: name,
        content: content,
        description: _description.text.trim(),
        tags: widget.snippet.tags,
        isGlobal: _isGlobal,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EzTextField(controller: _name, label: '名称', enabled: !_busy),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(
              controller: _content,
              label: '命令内容',
              mono: true,
              maxLines: 6,
              minLines: 4,
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(controller: _description, label: '说明', enabled: !_busy),
            const SizedBox(height: EizhuTokens.spaceSm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('全局片段', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: p.fg)),
              subtitle: Text('在任意服务器会话中可用',
                  style: TextStyle(fontSize: 12.5, color: p.fg4)),
              value: _isGlobal,
              onChanged: _busy ? null : (v) => setState(() => _isGlobal = v),
            ),
            const SizedBox(height: EizhuTokens.spaceMd),
            EzBusyButton(label: '保存', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
