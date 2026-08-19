import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:intl/intl.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _rooms = [];
  String _searchQuery = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchRooms();
  }

  Future<void> _fetchRooms() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final res = await ApiClient().dio.get('/chat/rooms');
      final data = res.data['data'];
      final list = data is List ? data : [];
      setState(() {
        _rooms = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() { _error = 'Could not load conversations.'; _isLoading = false; });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _rooms;
    final q = _searchQuery.toLowerCase();
    return _rooms.where((r) {
      final name = (r['other_user_name'] ?? r['name'] ?? '').toString().toLowerCase();
      return name.contains(q);
    }).toList();
  }

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        return DateFormat('h:mm a').format(dt);
      }
      return DateFormat('MMM d').format(dt);
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────────
          Container(
            color: AppColors.primary,
            padding: EdgeInsets.only(
              top: topPad + h * 0.01,
              left: w * 0.05,
              right: w * 0.05,
              bottom: h * 0.02,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'Messages',
                      style: TextStyle(
                        fontSize: w * 0.052,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, color: AppColors.white),
                      onPressed: _fetchRooms,
                      tooltip: 'Refresh',
                    ),
                  ],
                ),
                SizedBox(height: h * 0.015),
                // Search bar
                Container(
                  height: h * 0.056,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      SizedBox(width: w * 0.04),
                      Icon(Icons.search_rounded, size: w * 0.05, color: AppColors.textHint),
                      SizedBox(width: w * 0.025),
                      Expanded(
                        child: TextField(
                          onChanged: (v) => setState(() => _searchQuery = v),
                          style: TextStyle(fontSize: w * 0.036, color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Search conversations...',
                            hintStyle: TextStyle(fontSize: w * 0.036, color: AppColors.textHint),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Body ──────────────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildError()
                    : _filtered.isEmpty
                        ? _buildEmpty()
                        : RefreshIndicator(
                            onRefresh: _fetchRooms,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: _filtered.length,
                              separatorBuilder: (_, __) => Divider(height: 1, color: AppColors.border),
                              itemBuilder: (ctx, i) {
                                final room = _filtered[i];
                                final roomId = room['id']?.toString() ?? '';
                                final name = room['other_user_name']?.toString() ??
                                    room['name']?.toString() ?? 'Unknown';
                                final lastMsg = room['last_message']?.toString() ?? 'No messages yet';
                                final lastTime = _formatTime(room['last_message_at']?.toString());
                                final unread = (room['unread_count'] as num?)?.toInt() ?? 0;
                                final avatarUrl = room['other_user_avatar']?.toString() ?? '';

                                return _ChatTile(
                                  roomId: roomId,
                                  name: name,
                                  lastMsg: lastMsg,
                                  time: lastTime,
                                  unread: unread,
                                  avatarUrl: avatarUrl,
                                  w: w,
                                  h: h,
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 64, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _fetchRooms,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.chat_bubble_outline_rounded, size: 64, color: AppColors.textHint),
            const SizedBox(height: 16),
            const Text(
              'No conversations yet',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'When a landlord starts a chat with you after your application, it will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  final String roomId;
  final String name;
  final String lastMsg;
  final String time;
  final int unread;
  final String avatarUrl;
  final double w;
  final double h;

  const _ChatTile({
    required this.roomId,
    required this.name,
    required this.lastMsg,
    required this.time,
    required this.unread,
    required this.avatarUrl,
    required this.w,
    required this.h,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        '/chat/detail',
        arguments: {'roomId': roomId, 'name': name},
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: w * 0.05, vertical: h * 0.014),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: w * 0.065,
              backgroundColor: AppColors.inputBg,
              backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
              child: avatarUrl.isEmpty
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: TextStyle(fontSize: w * 0.045, fontWeight: FontWeight.bold, color: AppColors.primary),
                    )
                  : null,
            ),
            SizedBox(width: w * 0.035),

            // Name + last message
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: w * 0.037,
                      fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    lastMsg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: w * 0.031,
                      color: unread > 0 ? AppColors.textPrimary : AppColors.textSecondary,
                      fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(width: w * 0.02),

            // Time + unread badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontSize: w * 0.028,
                    color: unread > 0 ? AppColors.primary : AppColors.textHint,
                    fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 5),
                if (unread > 0)
                  Container(
                    width: w * 0.055,
                    height: w * 0.055,
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: Center(
                      child: Text(
                        '$unread',
                        style: TextStyle(fontSize: w * 0.028, fontWeight: FontWeight.w700, color: AppColors.white),
                      ),
                    ),
                  )
                else
                  SizedBox(height: w * 0.055),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
