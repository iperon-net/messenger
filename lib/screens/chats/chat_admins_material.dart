import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../components.dart';
import '../../cubit.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' as models;
import 'chat_create_common.dart';
import 'chat_info_common.dart';
import 'chats_new_material.dart';

/// «Администраторы» (Android) — профиль чата → админ.
Future<void> showChatAdminsMaterial(BuildContext context, ChatCubit cubit) {
  return Navigator.of(context).push<void>(
    FullSwipeBackRoute(
      builder: (_) => BlocProvider.value(value: cubit, child: const ChatAdminsMaterial()),
    ),
  );
}

/// «Права админа» / «Новый админ» (Android) для [member].
Future<void> showChatAdminRightsMaterial(BuildContext context, ChatCubit cubit, models.ChatMember member) {
  return Navigator.of(context).push<void>(
    FullSwipeBackRoute(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: ChatAdminRightsMaterial(member: member),
      ),
    ),
  );
}

Widget _card(List<Widget> children) => Card(
  margin: const EdgeInsets.symmetric(horizontal: 12),
  clipBehavior: Clip.antiAlias,
  child: Column(children: children),
);

/// Владелец и админы (со «званием»); тап — права (если можно), «Добавить
/// админа» — выбор из участников.
class ChatAdminsMaterial extends StatelessWidget {
  const ChatAdminsMaterial({super.key});

  Future<void> _add(BuildContext context, ChatState state) async {
    final cubit = context.read<ChatCubit>();
    final candidates = pickableMembers(state.members);
    final member = await Navigator.of(context).push<models.ChatMember>(
      FullSwipeBackRoute(
        builder: (_) => _PickMemberMaterial(candidates: candidates, search: cubit.findMembers),
      ),
    );
    if (member != null && context.mounted) await showChatAdminRightsMaterial(context, cubit, member);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        final chat = state.chat;
        final admins = [
          for (final m in state.members)
            if (m.role == models.ChatRole.owner || m.role == models.ChatRole.admin) m,
        ];
        return Scaffold(
          backgroundColor: scheme.surfaceContainerLow,
          appBar: AppBar(backgroundColor: scheme.surfaceContainerLow, title: Text(t.screenChatAdmins.admins)),
          body: chat == null
              ? const SizedBox.shrink()
              : SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.only(top: 8),
                    children: [
                      _card([
                        if (myChatRights(chat, state.members).addAdmins)
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: scheme.primaryContainer,
                              child: Icon(Icons.person_add_alt, color: scheme.onPrimaryContainer),
                            ),
                            title: Text(
                              chat.inCommunity ? t.screenChatAdmins.addModerator : t.screenChatAdmins.addAdmin,
                              style: TextStyle(color: scheme.primary),
                            ),
                            onTap: () => _add(context, state),
                          ),
                        for (final admin in admins)
                          ListTile(
                            leading: ContactAvatar(contact: admin),
                            title: Text(admin.isSelf ? t.screenChatInfo.you : admin.name),
                            subtitle: Text(memberRoleLabel(t, admin, chat) ?? ''),
                            onTap: canPromoteMember(chat, state.members, admin)
                                ? () => showChatAdminRightsMaterial(context, context.read<ChatCubit>(), admin)
                                : (canSetOwnRank(chat, admin) ? () => _editOwnRank(context, admin) : null),
                          ),
                      ]),
                      createNoteMaterial(context, chatAdminsFooter(t, chat)),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// Выбор участника для «Добавить админа / модератора»: недавно активные, а
/// поиском — любой участник (в большом чате всех не перечислить).

/// Владелец: своё звание (подпись рядом с именем в сообщениях и в списке
/// участников). Не сохранилось (нет сети, отказ) — объяснит окно чата.
Future<void> _editOwnRank(BuildContext context, models.ChatMember self) async {
  final t = context.t.screenChatAdmins;
  final cubit = context.read<ChatCubit>();
  final controller = TextEditingController(text: self.rank);
  final rank = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(t.ownRankTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.ownRankMessage),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: true,
            maxLength: 16,
            decoration: InputDecoration(hintText: t.ownRankHint),
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(dialogContext.t.common.cancel)),
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(controller.text), child: Text(dialogContext.t.common.save)),
      ],
    ),
  );
  controller.dispose();
  if (rank != null && rank.trim() != self.rank) await cubit.setOwnRank(self, rank);
}

class _PickMemberMaterial extends StatefulWidget {
  final List<models.ChatMember> candidates;
  final Future<List<models.ChatMember>> Function(String query) search;

  const _PickMemberMaterial({required this.candidates, required this.search});

  @override
  State<_PickMemberMaterial> createState() => _PickMemberMaterialState();
}

class _PickMemberMaterialState extends State<_PickMemberMaterial> {
  final _query = TextEditingController();
  List<models.ChatMember>? _found;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) return setState(() => _found = null);
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final found = await widget.search(value);
      if (mounted && _query.text == value) setState(() => _found = pickableMembers(found));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final list = _found ?? widget.candidates;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLow,
      appBar: AppBar(backgroundColor: scheme.surfaceContainerLow, title: Text(t.screenChatAdmins.pickMember)),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(top: 8),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: SearchFieldMaterial(controller: _query, hintText: t.screenChatInfo.membersSearch, onChanged: _onChanged),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  _found == null ? t.screenChatAdmins.noCandidates : t.screenChatInfo.membersNotFound,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              )
            else ...[
              _card([for (final m in list) ContactTileMaterial(contact: m, onTap: () => Navigator.of(context).pop(m))]),
              if (_found != null) createNoteMaterial(context, t.screenChatInfo.membersSearchNote),
            ],
          ],
        ),
      ),
    );
  }
}

/// Права админа: переключатели (не шире своих, если мы не владелец),
/// «звание»; у действующего админа — «Снять админа»; владельцу — «Передать
/// владение».
class ChatAdminRightsMaterial extends StatefulWidget {
  final models.ChatMember member;

  const ChatAdminRightsMaterial({super.key, required this.member});

  @override
  State<ChatAdminRightsMaterial> createState() => _ChatAdminRightsMaterial();
}

class _ChatAdminRightsMaterial extends State<ChatAdminRightsMaterial> {
  late models.ChatAdminRights _rights;
  late final _rankController = TextEditingController(text: widget.member.rank);
  bool _saving = false;
  // Передача владения в полёте: проверка облачного пароля (OPAQUE, Argon2id —
  // около секунды) и сам запрос — спиннер на пункте, повторный тап закрыт.
  bool _transferring = false;

  bool get _isAdmin => widget.member.role == models.ChatRole.admin;

  @override
  void initState() {
    super.initState();
    final state = context.read<ChatCubit>().state;
    final mine = state.chat == null ? const models.ChatAdminRights() : myChatRights(state.chat!, state.members);
    // Новому — стандартный набор, но не шире наших прав.
    _rights = _isAdmin ? widget.member.rights : _intersect(models.ChatAdminRights.standard, mine);
  }

  @override
  void dispose() {
    _rankController.dispose();
    super.dispose();
  }

  models.ChatAdminRights _intersect(models.ChatAdminRights a, models.ChatAdminRights b) {
    var result = const models.ChatAdminRights();
    for (final right in ChatAdminRight.values) {
      result = withAdminRight(result, right, adminRightOf(a, right) && adminRightOf(b, right));
    }
    return result;
  }

  Future<bool> _confirm(String title, String message, String label) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(label),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    // Не сохранилось (нет сети, отказ сервера — объяснит окно чата) —
    // остаёмся на экране.
    final saved = await context.read<ChatCubit>().setAdmin(widget.member, _rights, _rankController.text);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _dismiss() async {
    final t = context.t.screenChatAdmins;
    final cubit = context.read<ChatCubit>();
    final moderator = cubit.state.chat?.inCommunity ?? false;
    final name = widget.member.name;
    final confirmed = moderator
        ? await _confirm(t.dismissModeratorTitle(name: name), t.dismissModeratorMessage, t.dismissModerator)
        : await _confirm(t.dismissTitle(name: name), t.dismissMessage, t.dismiss);
    if (!confirmed) return;
    if (await cubit.removeAdmin(widget.member) && mounted) Navigator.of(context).pop();
  }

  Future<void> _transfer() async {
    final t = context.t.screenChatAdmins;
    final cubit = context.read<ChatCubit>();
    final name = widget.member.name;
    if (!await _confirm(t.transferTitle(name: name), t.transferMessage(name: name), t.transfer)) return;
    // Сервер подтверждает облачным паролем (демо — без пароля).
    var password = '';
    if (cubit.transferNeedsPassword) {
      password = await _askPassword() ?? '';
      if (password.isEmpty) return;
    }
    if (!mounted) return;
    setState(() => _transferring = true);
    final result = await cubit.transferOwnership(widget.member, password: password);
    if (!mounted) return;
    setState(() => _transferring = false);
    switch (result) {
      case ChatTransferResult.done:
        Navigator.of(context).pop();
      case ChatTransferResult.passwordRequired:
        await _passwordRequired();
      case ChatTransferResult.failed:
        // Нет сети / неверный пароль — объяснит окно чата.
        break;
    }
  }

  /// Облачный пароль для передачи владения; `null` — отмена.
  Future<String?> _askPassword() async {
    final t = context.t.screenChatAdmins;
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.transferPasswordTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.transferPasswordMessage),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              // null, а не []: окно автозаполнения Android прятало бы клавиатуру
              // (CLAUDE.md, «Android: autofill popup closes the keyboard»).
              autofillHints: null,
              decoration: InputDecoration(labelText: t.passwordHint, floatingLabelBehavior: FloatingLabelBehavior.always),
              onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(dialogContext.t.common.cancel)),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(t.transfer),
          ),
        ],
      ),
    );
    controller.dispose();
    return password == null || password.isEmpty ? null : password;
  }

  /// Облачного пароля нет — предложить включить (настройки конфиденциальности).
  Future<void> _passwordRequired() async {
    final t = context.t.screenChatAdmins;
    final setup = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.cloudPasswordRequiredTitle),
        content: Text(t.cloudPasswordRequiredMessage),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(t.cloudPasswordSetup)),
        ],
      ),
    );
    if ((setup ?? false) && mounted) await context.push('/settings/privacy_and_security/cloud_password');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tc = t.screenChatAdmins;
    final scheme = Theme.of(context).colorScheme;
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        final chat = state.chat;
        if (chat == null) return const SizedBox.shrink();
        final mine = myChatRights(chat, state.members);
        final owner = chat.myRole == models.ChatRole.owner;
        // Владелец чата сообщества — всегда владелец сообщества: владение
        // передаётся только у всего сообщества.
        final canTransfer = owner && !chat.inCommunity && canTransferOwnership(chat, widget.member);
        final canDismiss = canRemoveAdmin(chat, state.members, widget.member);
        final status = contactStatus(t, widget.member);
        return Scaffold(
          backgroundColor: scheme.surfaceContainerLow,
          appBar: AppBar(
            backgroundColor: scheme.surfaceContainerLow,
            title: Text(chat.inCommunity ? (_isAdmin ? tc.moderatorRights : tc.newModerator) : (_isAdmin ? tc.adminRights : tc.newAdmin)),
            actions: [
              _saving
                  ? const Padding(
                      padding: EdgeInsets.only(right: 16),
                      child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                    )
                  : IconButton(tooltip: t.common.save, onPressed: _save, icon: const Icon(Icons.check)),
            ],
          ),
          body: SafeArea(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              children: [
                _card([
                  ListTile(
                    leading: ContactAvatar(contact: widget.member, size: 44),
                    title: Text(widget.member.name),
                    subtitle: Text(status.text),
                  ),
                ]),
                createHeaderMaterial(context, tc.rightsHeader),
                _card([
                  for (final right in adminRightsFor(chat))
                    SwitchListTile(
                      title: Text(adminRightLabel(t, right)),
                      value: adminRightOf(_rights, right),
                      // Своего права нет — выдать его нельзя.
                      onChanged: adminRightOf(mine, right)
                          ? (value) => setState(() => _rights = withAdminRight(_rights, right, value))
                          : null,
                    ),
                ]),
                if (chat.inCommunity)
                  createNoteMaterial(context, tc.moderatorRightsFooter)
                else if (!owner)
                  createNoteMaterial(context, tc.rightsFooterLimited)
                else if (chat.type != models.ChatType.channel)
                  createNoteMaterial(context, tc.anonymousFooter),
                createHeaderMaterial(context, tc.rankHeader),
                _card([
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: _rankController,
                      maxLength: 16,
                      decoration: InputDecoration(
                        labelText: tc.rankHeader,
                        hintText: chat.inCommunity ? tc.moderatorRankHint : tc.rankHint,
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      ),
                    ),
                  ),
                ]),
                createNoteMaterial(context, tc.rankFooter),
                if (canDismiss || canTransfer) ...[
                  const SizedBox(height: 8),
                  _card([
                    if (canTransfer)
                      ListTile(
                        title: Text(tc.transfer, style: TextStyle(color: scheme.error)),
                        trailing: _transferring
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : null,
                        onTap: _transferring ? null : _transfer,
                      ),
                    if (canDismiss)
                      ListTile(
                        title: Text(chat.inCommunity ? tc.dismissModerator : tc.dismiss, style: TextStyle(color: scheme.error)),
                        onTap: _dismiss,
                      ),
                  ]),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
