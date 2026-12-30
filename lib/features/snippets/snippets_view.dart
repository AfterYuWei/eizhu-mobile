import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';

/// 打开新建或编辑命令片段弹层（供片段页与终端内快捷弹层共用）。
Future<void> showSnippetEditSheet(
  BuildContext context, {
  SnippetEntity? snippet,
}) {
  final target = snippet ?? emptySnippet;
  return ezShowSheet<void>(
    context: context,
    title: target.id.isEmpty ? '新片段' : '编辑片段',
    titleAction: target.id.isEmpty
        ? null
        : _SnippetSheetDelete(snippet: target),
    builder: (_) => _SnippetEditSheet(snippet: target),
  );
}

/// 片段页（独立路由，自首页标题栏「片段」按钮进入）。
class SnippetsView extends ConsumerStatefulWidget {
  const SnippetsView({super.key});

  @override
  ConsumerState<SnippetsView> createState() => _SnippetsViewState();
}

class _SnippetsViewState extends ConsumerState<SnippetsView> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = EizhuPalette.of(context);
    final snippets =
        ref.watch(snippetsProvider).asData?.value ?? const <SnippetEntity>[];
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? snippets
        : snippets.where((s) {
            return s.name.toLowerCase().contains(q) ||
                s.content.toLowerCase().contains(q) ||
                s.description.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('片段'),
        bottom: snippets.isEmpty
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: '搜索片段名称或命令',
                      prefixIcon: const Icon(LucideIcons.search, size: 19),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: '清除搜索',
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(LucideIcons.x, size: 18),
                            ),
                    ),
                  ),
                ),
              ),
      ),
      floatingActionButton: snippets.isEmpty
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab-snippets',
              onPressed: () => showSnippetEditSheet(context),
              icon: const Icon(LucideIcons.plus),
              label: const Text('新片段'),
            ),
      body: Builder(
        builder: (context) => snippets.isEmpty
            ? Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top,
                ),
                child: EzEmptyState(
                  icon: LucideIcons.squareTerminal,
                  title: '暂无片段',
                  message: '保存常用命令，在任意会话中一键发送',
                  action: FilledButton.icon(
                    onPressed: () => showSnippetEditSheet(context),
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: const Text('新片段'),
                  ),
                ),
              )
            : filtered.isEmpty
            ? Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top,
                ),
                child: const EzEmptyState(
                  icon: LucideIcons.search,
                  title: '无匹配片段',
                  message: '换个关键词试试',
                ),
              )
            : EzEdgeFade(
                child: ListView.separated(
                  padding: ezFadeScrollPadding(
                    context,
                    horizontal: 20,
                    top: 4,
                    bottom: 88,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: EizhuTokens.spaceSm),
                  itemBuilder: (context, index) {
                    final s = filtered[index];
                    return EzPanel(
                      padding: EdgeInsets.zero,
                      radius: EizhuTokens.radiusXl,
                      child: EzListRow(
                        large: true,
                        showChevron: false,
                        leading: SizedBox(
                          width: 44,
                          height: 44,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: pal.elevated,
                              borderRadius: BorderRadius.circular(
                                EizhuTokens.radiusLg,
                              ),
                            ),
                            child: Icon(
                              LucideIcons.squareTerminal,
                              size: 20,
                              color: pal.fg3,
                            ),
                          ),
                        ),
                        title: s.name,
                        subtitle: s.content.replaceAll('\n', ' ↵ '),
                        subtitleMono: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (s.isGlobal) ...[
                              EzStatusPill('全局', color: pal.accent),
                              const SizedBox(width: 2),
                            ],
                            IconButton(
                              tooltip: '复制命令',
                              icon: Icon(
                                LucideIcons.copy,
                                size: 18,
                                color: pal.fg3,
                              ),
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: s.content),
                                );
                                HapticFeedback.lightImpact();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('已复制命令内容')),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        onTap: () => showSnippetEditSheet(context, snippet: s),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(EizhuTokens.radiusXl),
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _SnippetSheetDelete extends ConsumerWidget {
  final SnippetEntity snippet;

  const _SnippetSheetDelete({required this.snippet});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: '删除片段',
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
    if (_busy) return;
    final name = _name.text.trim();
    final content = _content.text;
    if (name.isEmpty || content.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('名称和命令内容不能为空')));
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EzTextField(
              controller: _name,
              label: '名称',
              hint: '例如：查看磁盘空间',
              textInputAction: TextInputAction.next,
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(
              controller: _content,
              label: '命令内容',
              hint: '例如：df -h',
              mono: true,
              maxLines: 6,
              minLines: 4,
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(
              controller: _description,
              label: '说明',
              hint: '命令用途说明（可选）',
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '全局片段',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: p.fg,
                ),
              ),
              subtitle: Text(
                '在任意服务器会话中可用',
                style: TextStyle(fontSize: 12.5, color: p.fg4),
              ),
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
