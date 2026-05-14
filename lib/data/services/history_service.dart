import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class HistoryItem {
  final String id;
  final String title;
  final String content;
  final String platform; // 'WordPress'
  final DateTime dateTime;
  final String? imageUrl;
  final String? link;
  final String type; // 'post', 'image'

  HistoryItem({
    required this.id,
    required this.title,
    required this.content,
    required this.platform,
    required this.dateTime,
    this.imageUrl,
    this.link,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'platform': platform,
    'dateTime': dateTime.toIso8601String(),
    'imageUrl': imageUrl,
    'link': link,
    'type': type,
  };

  factory HistoryItem.fromJson(Map<String, dynamic> json) => HistoryItem(
    id: json['id'],
    title: json['title'],
    content: json['content'],
    platform: json['platform'],
    dateTime: DateTime.parse(json['dateTime']),
    imageUrl: json['imageUrl'],
    link: json['link'],
    type: json['type'] ?? 'post',
  );
}

class HistoryService {
  static const String _kHistoryKey = 'mkt_history';

  Future<void> saveHistory(HistoryItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> historyStrings = prefs.getStringList(_kHistoryKey) ?? [];
    
    historyStrings.insert(0, jsonEncode(item.toJson()));
    
    // Keep only last 100 items to avoid bloating
    if (historyStrings.length > 100) {
      historyStrings.removeRange(100, historyStrings.length);
    }
    
    await prefs.setStringList(_kHistoryKey, historyStrings);
  }

  Future<List<HistoryItem>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> historyStrings = prefs.getStringList(_kHistoryKey) ?? [];
    
    return historyStrings
        .map((s) => HistoryItem.fromJson(jsonDecode(s)))
        .toList();
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHistoryKey);
  }
}
