import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/mutations.dart';

/// 打开新建或重命名分组弹层。
Future<void> showGroupEditSheet(
  BuildContext context, {
  GroupEntity? existing,
  String? parentId,
}) {
  final target = existing ?? emptyGroup;
  final isNew = target.id.isEmpty;
  return ezShowSheet<void>(
    context: context,
    title: isNew ? (parentId == null ? '新分组' : '新建子分组') : '重命名分组',
    titleAction: isNew ? null : _GroupSheetDelete(group: target),
    builder: (_) => _GroupEditSheet(group: target, parentId: parentId),
  );
}

/// 删除分组前确认；分组内服务器会自动移回未分组列表。
Future<bool> confirmDeleteGroup(
  BuildContext context,
  WidgetRef ref,
  GroupEntity group,
) async {
  final confirmed = await ezConfirmDialog(
    context,
    title: '删除分组',
    message: '确定删除「${group.name}」？分组内的服务器不会被删除，将自动移回未分组列表。',
    confirmLabel: '删除',
    danger: true,
  );
  if (!confirmed) return false;
  await ItemMutations.deleteGroup(ref, group);
  return true;
}

class _GroupSheetDelete extends ConsumerWidget {
  const _GroupSheetDelete({required this.group});

  final GroupEntity group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: '删除分组',
      icon: Icon(LucideIcons.trash2, size: 17, color: EizhuExt.of(context).red),
      onPressed: () async {
        final deleted = await confirmDeleteGroup(context, ref, group);
        if (deleted && context.mounted) Navigator.of(context).pop();
      },
    );
  }
}

class _GroupEditSheet extends ConsumerStatefulWidget {
  const _GroupEditSheet({required this.group, this.parentId});

  final GroupEntity group;
  final String? parentId;

  @override
  ConsumerState<_GroupEditSheet> createState() => _GroupEditSheetState();
}

class _GroupEditSheetState extends ConsumerState<_GroupEditSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.group.name,
  );
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('分组名称不能为空')));
      return;
    }
    setState(() => _busy = true);
    try {
      await ItemMutations.saveGroup(
        ref,
        widget.group,
        name,
        parentId: widget.parentId,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EzTextField(
              controller: _name,
              label: '分组名称',
              hint: '例如：生产环境、测试集群',
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceMd),
            EzBusyButton(label: '保存', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
