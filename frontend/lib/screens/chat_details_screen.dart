import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/provider/screens_provider.dart';
import 'package:tenant_and_landlord_application/provider/screens_state.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:intl/intl.dart';
import 'package:tenant_and_landlord_application/core/socket_service.dart';

class ChatDetailScreen extends ConsumerStatefulWidget {
  const ChatDetailScreen({super.key});

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  late String _roomId;
  String _otherUserName = 'Chat';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Read route arguments — {roomId, name}
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        _roomId = args['roomId']?.toString() ?? '';
        _otherUserName = args['name']?.toString() ?? 'Chat';
      } else if (args is String) {
        _roomId = args;
      } else {
        _roomId = '';
      }
      if (_roomId.isNotEmpty) {
        ref.read(chatDetailProvider.notifier).loadMessages(_roomId);
        _initSocket();
      }
    });
  }

  void _initSocket() async {
    final socketService = SocketService();
    await socketService.connect();
    final socket = socketService.socket;
    if (socket != null) {
      socket.emit('join-room', {'roomId': _roomId});
      
      socket.on('new-message', (data) {
        if (!mounted) return;
        final m = data as Map<String, dynamic>;
        final newMsg = ChatMessageItem(
          id: m['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
          senderId: m['sender_id']?.toString() ?? '',
          senderName: m['sender_name']?.toString() ?? 'User',
          content: m['content']?.toString() ?? '',
          createdAt: m['created_at']?.toString() ?? DateTime.now().toIso8601String(),
          isMe: false, // It's from someone else if we receive it here
          isRead: true, // Auto read when we are in the room
        );
        ref.read(chatDetailProvider.notifier).addMessage(newMsg);
      });

      socket.on('message-seen', (data) {
        if (!mounted) return;
        final messageId = data['message_id'];
        if (messageId != null) {
          ref.read(chatDetailProvider.notifier).markAsRead(messageId.toString());
        }
      });
    }
  }

  @override
  void dispose() {
    final socket = SocketService().socket;
    if (socket != null) {
      socket.off('new-message');
      socket.off('message-seen');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatDetailProvider);
    final notif = ref.read(chatDetailProvider.notifier);
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    final pad = w * 0.05;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────
            Container(
              color: AppColors.white,
              padding: EdgeInsets.symmetric(
                horizontal: pad,
                vertical: h * 0.015,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: w * 0.06,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(width: w * 0.03),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: w * 0.022,
                            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                            child: Text(
                              _otherUserName.isNotEmpty ? _otherUserName[0].toUpperCase() : '?',
                              style: TextStyle(
                                fontSize: w * 0.022,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          SizedBox(width: w * 0.015),
                          Text(
                            _otherUserName,
                            style: TextStyle(
                              fontSize: w * 0.046,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      CircleAvatar(
                        radius: w * 0.048,
                        backgroundImage: const NetworkImage(
                          'https://i.pravatar.cc/100?img=8',
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: h * 0.015),
                  Text(
                    'Messages',
                    style: TextStyle(
                      fontSize: w * 0.065,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: h * 0.004),
                  Text(
                    'Conversations with your property managers',
                    style: TextStyle(
                      fontSize: w * 0.033,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Container(
                color: AppColors.white,
                margin: EdgeInsets.only(top: h * 0.01),
                child: Column(
                  children: [
                    // Landlord info bar
                    Container(
                      margin: EdgeInsets.all(pad * 0.8),
                      padding: EdgeInsets.all(pad * 0.9),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.07),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: w * 0.07,
                                backgroundImage: const NetworkImage(
                                  'https://i.pravatar.cc/100?img=8',
                                ),
                              ),
                              Positioned(
                                bottom: 2,
                                right: 2,
                                child: Container(
                                  width: w * 0.033,
                                  height: w * 0.033,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2ECC71),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.white,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(width: w * 0.03),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Marcus Thorne',
                                  style: TextStyle(
                                    fontSize: w * 0.04,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Property Manager • Unit 4B',
                                  style: TextStyle(
                                    fontSize: w * 0.031,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.phone_outlined,
                            size: w * 0.055,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(width: w * 0.04),
                          Icon(
                            Icons.more_vert_rounded,
                            size: w * 0.055,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),

                    // Messages
                    Expanded(
                      child: state.isLoading 
                          ? const Center(child: CircularProgressIndicator()) 
                          : ListView.builder(
                              padding: EdgeInsets.symmetric(horizontal: pad * 0.8),
                              itemCount: state.messages.length + 1,
                              itemBuilder: (_, i) {
                                if (i == 0) {
                                  return Center(
                                    child: Container(
                                      margin: EdgeInsets.symmetric(
                                        vertical: h * 0.015,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: w * 0.04,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.inputBg,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        'TODAY',
                                        style: TextStyle(
                                          fontSize: w * 0.028,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textHint,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                final msg = state.messages[i - 1];
                                if (state.isTyping && i == state.messages.length) {
                                  return Column(
                                    children: [
                                      _MessageBubble(msg: msg, w: w, h: h),
                                      _TypingBubble(w: w, h: h),
                                    ],
                                  );
                                }
                                return _MessageBubble(msg: msg, w: w, h: h);
                              },
                            ),
                    ),

                    // Input bar
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: pad * 0.8,
                        vertical: h * 0.015,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: w * 0.1,
                            height: w * 0.1,
                            decoration: const BoxDecoration(
                              color: AppColors.inputBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add_rounded,
                              size: w * 0.055,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(width: w * 0.025),
                          Container(
                            width: w * 0.1,
                            height: w * 0.1,
                            decoration: const BoxDecoration(
                              color: AppColors.inputBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.image_outlined,
                              size: w * 0.055,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(width: w * 0.025),
                          Expanded(
                            child: Container(
                              height: w * 0.12,
                              padding: EdgeInsets.symmetric(
                                horizontal: w * 0.04,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.inputBg,
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: TextField(
                                onChanged: notif.updateMessage,
                                controller: TextEditingController(text: state.typedMessage)..selection = TextSelection.fromPosition(TextPosition(offset: state.typedMessage.length)),
                                style: TextStyle(
                                  fontSize: w * 0.036,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Type a message...',
                                  hintStyle: TextStyle(
                                    fontSize: w * 0.036,
                                    color: AppColors.textHint,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: w * 0.025),
                          GestureDetector(
                            onTap: () {
                              if (state.typedMessage.trim().isNotEmpty) {
                                notif.sendMessage(_roomId);
                                final socket = SocketService().socket;
                                if (socket != null) {
                                  socket.emit('send-message', {
                                    'roomId': _roomId,
                                    'content': state.typedMessage.trim(),
                                  });
                                }
                              }
                            },
                            child: Container(
                              width: w * 0.12,
                              height: w * 0.12,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.send_rounded,
                                size: w * 0.055,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessageItem msg;
  final double w;
  final double h;
  const _MessageBubble({required this.msg, required this.w, required this.h});

  @override
  Widget build(BuildContext context) {
    String formattedTime = '';
    try {
      final localTime = DateTime.parse(msg.createdAt).toLocal();
      formattedTime = DateFormat.jm().format(localTime);
    } catch (_) {
      formattedTime = msg.createdAt;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: h * 0.015),
      child: Row(
        mainAxisAlignment: msg.isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!msg.isMe) ...[
            CircleAvatar(
              radius: w * 0.045,
              backgroundImage: const NetworkImage(
                'https://i.pravatar.cc/100?img=8',
              ),
            ),
            SizedBox(width: w * 0.02),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: msg.isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: w * 0.045,
                    vertical: h * 0.014,
                  ),
                  decoration: BoxDecoration(
                    color: msg.isMe ? AppColors.primary : AppColors.inputBg,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(msg.isMe ? 18 : 4),
                      bottomRight: Radius.circular(msg.isMe ? 4 : 18),
                    ),
                  ),
                  child: Text(
                    msg.content,
                    style: TextStyle(
                      fontSize: w * 0.035,
                      color: msg.isMe ? AppColors.white : AppColors.textPrimary,
                      height: 1.5,
                    ),
                  ),
                ),
                SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formattedTime,
                      style: TextStyle(
                        fontSize: w * 0.028,
                        color: AppColors.textHint,
                      ),
                    ),
                    if (msg.isMe) ...[
                      SizedBox(width: 4),
                      Icon(
                        Icons.done_all_rounded,
                        size: w * 0.035,
                        color: msg.isRead ? const Color(0xFF34B7F1) : AppColors.textHint, // WhatsApp blue if seen, grey if not
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (msg.isMe) SizedBox(width: w * 0.02),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  final double w;
  final double h;
  const _TypingBubble({required this.w, required this.h});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: h * 0.015),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          CircleAvatar(
            radius: w * 0.045,
            backgroundImage: const NetworkImage(
              'https://i.pravatar.cc/100?img=8',
            ),
          ),
          SizedBox(width: w * 0.02),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: w * 0.05,
              vertical: h * 0.018,
            ),
            decoration: const BoxDecoration(
              color: AppColors.inputBg,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (i) => Container(
                  width: w * 0.022,
                  height: w * 0.022,
                  margin: EdgeInsets.symmetric(horizontal: w * 0.008),
                  decoration: const BoxDecoration(
                    color: AppColors.textHint,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
