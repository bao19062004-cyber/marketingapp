import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../data/services/social_media_service.dart';
import '../widgets/glass_card.dart';

class InboxScreen extends StatefulWidget {
  final String token;
  final String fbPageId;
  final String igBusId;
  final bool isInstagram;

  const InboxScreen({
    super.key,
    required this.token,
    required this.fbPageId,
    required this.igBusId,
    this.isInstagram = false,
  });

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  List<dynamic> _posts = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchInbox();
  }

  Future<void> _fetchInbox() async {
    if (widget.token.isEmpty) return;
    setState(() => _isLoading = true);
    
    final service = SocialMediaService(accessToken: widget.token);
    final id = widget.isInstagram ? widget.igBusId : widget.fbPageId;
    
    if (id.isNotEmpty) {
      final data = await service.getRecentPosts(id, widget.isInstagram);
      setState(() => _posts = data);
    }
    setState(() => _isLoading = false);
  }

  void _showComments(String postId) async {
    final service = SocialMediaService(accessToken: widget.token);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => FutureBuilder<List<dynamic>>(
          future: service.getComments(postId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.cyanAccent));
            }
            final comments = snapshot.data ?? [];
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text("Bình luận (${comments.length})", style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: comments.isEmpty 
                    ? const Center(child: Text("Chưa có bình luận nào."))
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final c = comments[index];
                          final from = c['from'] ?? {'name': 'Người dùng', 'picture': {'data': {'url': ''}}};
                          return ListTile(
                            leading: CircleAvatar(backgroundImage: NetworkImage(from['picture']?['data']?['url'] ?? '')),
                            title: Text(from['name'] ?? 'Ẩn danh', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            subtitle: Text(c['message'] ?? c['text'] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          );
                        },
                      ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.isInstagram ? "Instagram Inbox" : "Facebook Inbox",
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(onPressed: _fetchInbox, icon: const Icon(Icons.refresh, color: Colors.cyanAccent)),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
        : _posts.isEmpty
            ? const Center(child: Text("Không có dữ liệu bài viết."))
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: _posts.length,
                itemBuilder: (context, index) {
                  final post = _posts[index];
                  final content = post['message'] ?? post['caption'] ?? 'Media post';
                  final imgUrl = post['full_picture'] ?? post['media_url'];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (imgUrl != null) 
                                ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(imgUrl, width: 50, height: 50, fit: BoxFit.cover)),
                              const SizedBox(width: 12),
                              Expanded(child: Text(content, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
                            ],
                          ),
                          const Divider(color: Colors.white10, height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () => _showComments(post['id']),
                                icon: const Icon(Icons.comment_outlined, size: 18, color: Colors.cyanAccent),
                                label: const Text("Xem bình luận", style: TextStyle(color: Colors.cyanAccent, fontSize: 12)),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
    );
  }
}
