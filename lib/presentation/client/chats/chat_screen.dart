import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/enums.dart';
import '../../../data/models/message_model.dart';
import '../../../providers/auth_provider.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String roomId;
  const ChatScreen({super.key, required this.roomId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();
  // Messages will come from your real-time API (e.g. WebSocket / 100ms data messages)
  final List<MessageModel> _messages = [];

  @override
  void initState() {
    super.initState();
    // TODO: Load messages for widget.roomId from your API
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (_scroll.hasClients && _scroll.position.hasContentDimensions) {
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final currentUserId = ref.read(authProvider).user?.id ?? 'me';
    final currentUserName = ref.read(authProvider).user?.name ?? 'Me';
    setState(() {
      _messages.add(MessageModel(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        roomId: widget.roomId,
        senderId: currentUserId,
        senderName: currentUserName,
        content: text,
        type: MessageType.text,
        isRead: false,
        timestamp: DateTime.now(),
      ));
      _ctrl.clear();
    });
    // TODO: Send message via your API/WebSocket
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _ctrl.dispose(); _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(authProvider).user?.id ?? 'me';

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.navyButton,
            child: Icon(Icons.person_rounded, color: AppColors.navyChip, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Chat', style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.white, fontFamily: 'Poppins')),
            Row(children: [
              Container(width: 7, height: 7,
                  decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              const Text('Online', style: TextStyle(fontSize: 11, color: AppColors.navyChip, fontFamily: 'Poppins')),
            ]),
          ])),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam_rounded),
            tooltip: 'Join Video Call',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Video call via 100ms — coming soon'))),
          ),
          IconButton(
            icon: const Icon(Icons.phone_rounded),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Audio call via 100ms — coming soon'))),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
                color: AppColors.slate200, borderRadius: BorderRadius.circular(20)),
            child: Text('Today', style: AppTextStyles.caption),
          )),
        ),

        Expanded(child: _messages.isEmpty
            ? Center(child: Text('No messages yet. Say hello!',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)))
            : ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          itemCount: _messages.length,
          itemBuilder: (_, i) {
            final msg  = _messages[i];
            final mine = msg.senderId == currentUserId;
            return _MessageBubble(msg: msg, isMine: mine);
          },
        )),

        Container(
          color: AppColors.white,
          padding: EdgeInsets.fromLTRB(12, 8, 12, MediaQuery.of(context).padding.bottom + 8),
          child: Row(children: [
            IconButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('File sharing — coming soon'))),
              icon: const Icon(Icons.attach_file_rounded, color: AppColors.slate500),
            ),
            Expanded(
              child: TextField(
                controller: _ctrl,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  fillColor: AppColors.slate50,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: AppColors.navyLight)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _send,
              child: Container(
                width: 44, height: 44,
                decoration: const BoxDecoration(
                    color: AppColors.navyButton, shape: BoxShape.circle),
                child: const Icon(Icons.send_rounded, color: AppColors.white, size: 20),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final MessageModel msg;
  final bool isMine;
  const _MessageBubble({required this.msg, required this.isMine});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? AppColors.navyButton : AppColors.white,
          borderRadius: BorderRadius.only(
            topLeft:     const Radius.circular(16),
            topRight:    const Radius.circular(16),
            bottomLeft:  Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 1))],
        ),
        child: Column(crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
          Text(msg.content, style: TextStyle(
              fontSize: 14, fontFamily: 'Poppins', height: 1.4,
              color: isMine ? AppColors.white : AppColors.slate900)),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(Helpers.timeAgo(msg.timestamp), style: TextStyle(
                fontSize: 10, fontFamily: 'Poppins',
                color: isMine ? AppColors.navyChip : AppColors.slate500)),
            if (isMine) ...[
              const SizedBox(width: 4),
              Icon(msg.isRead ? Icons.done_all_rounded : Icons.done_rounded,
                  size: 12, color: msg.isRead ? AppColors.gold : AppColors.navyChip),
            ],
          ]),
        ]),
      ),
    );
  }
}
