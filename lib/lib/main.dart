import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String baseUrl = 'http://192.168.1.10:8000';

void main() => runApp(const SocialApp());

class SocialApp extends StatelessWidget {
  const SocialApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Social App',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const Gate(),
    );
  }
}

class Api {
  static Future<String?> getToken() async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<void> saveToken(String? t) async {
    final p = await SharedPreferences.getInstance()...import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

// अपने सर्वर का पता यहाँ डालें, आखिर में स्लैश नहीं
const String baseUrl = 'http://192.168.1.10:8000';

void main() => runApp(const SocialApp());

class SocialApp extends StatelessWidget {
  const SocialApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Social App',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const Gate(),
    );
  }
}

// ---------- API ----------
class Api {
  static Future<String?> getToken() async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<void> saveToken(String? t) async {
    final p = await SharedPreferences.getInstance();
    if (t == null) {
      await p.remove('token');
    } else {
      await p.setString('token', t);
    }
  }

  static Future<Map<String, String>> headers() async {
    final t = await getToken();
    return {'Authorization': 'Bearer $t'};
  }

  static Future<String?> signup(String u, String p) async {
    final r = await http.post(Uri.parse('$baseUrl/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': u, 'password': p}));
    if (r.statusCode == 200) {
      await saveToken(jsonDecode(r.body)['access_token']);
      return null;
    }
    return jsonDecode(r.body)['detail'].toString();
  }

  static Future<String?> login(String u, String p) async {
    final r = await http.post(Uri.parse('$baseUrl/login'), body: {'username': u, 'password': p});
    if (r.statusCode == 200) {
      await saveToken(jsonDecode(r.body)['access_token']);
      return null;
    }
    return jsonDecode(r.body)['detail'].toString();
  }

  static Future<List<dynamic>> feed() async {
    final r = await http.get(Uri.parse('$baseUrl/feed'), headers: await headers());
    if (r.statusCode != 200) throw Exception('feed failed');
    return jsonDecode(r.body);
  }

  static Future<Map<String, dynamic>> like(int id) async {
    final r = await http.post(Uri.parse('$baseUrl/posts/$id/like'), headers: await headers());
    return jsonDecode(r.body);
  }

  static Future<List<dynamic>> comments(int id) async {
    final r = await http.get(Uri.parse('$baseUrl/posts/$id/comments'), headers: await headers());
    return jsonDecode(r.body);
  }

  static Future<void> addComment(int id, String text) async {
    final h = await headers();
    h['Content-Type'] = 'application/json';
    await http.post(Uri.parse('$baseUrl/posts/$id/comments'),
        headers: h, body: jsonEncode({'text': text}));
  }

  static Future<bool> createPost(String path, String caption) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/posts'));
    req.headers.addAll(await headers());
    req.fields['caption'] = caption;
    req.files.add(await http.MultipartFile.fromPath('image', path));
    final res = await req.send();
    return res.statusCode == 200;
  }
}

// ---------- Gate ----------
class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  bool? loggedIn;
  @override
  void initState() {
    super.initState();
    Api.getToken().then((t) => setState(() => loggedIn = t != null));
  }

  @override
  Widget build(BuildContext context) {
    if (loggedIn == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return loggedIn! ? const FeedPage() : const AuthPage();
  }
}

// ---------- Login / Signup ----------
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final u = TextEditingController();
  final p = TextEditingController();
  String? error;
  bool busy = false;

  Future<void> submit(bool signup) async {
    setState(() { busy = true; error = null; });
    final err = signup ? await Api.signup(u.text.trim(), p.text) : await Api.login(u.text.trim(), p.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const FeedPage()));
    } else {
      setState(() { error = err; busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Social App')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          TextField(controller: u, decoration: const InputDecoration(labelText: 'Username')),
          TextField(controller: p, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 12),
          if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 12),
          if (busy) const CircularProgressIndicator() else Row(children: [
            Expanded(child: FilledButton(onPressed: () => submit(false), child: const Text('Login'))),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton(onPressed: () => submit(true), child: const Text('Sign up'))),
          ]),
        ]),
      ),
    );
  }
}

// ---------- Feed ----------
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});
  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  late Future<List<dynamic>> future = Api.feed();

  void reload() => setState(() => future = Api.feed());

  Future<void> newPost() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    final cap = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Caption'),
        content: TextField(controller: cap),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const...import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String baseUrl = 'http://192.168.1.10:8000';

void main() => runApp(const SocialApp());

class SocialApp extends StatelessWidget {
  const SocialApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Social App',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const Gate(),
    );
  }
}

class Api {
  static Future<String?> getToken() async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<void> saveToken(String? t) async {
    final p = await SharedPreferences.getInstance();
    if (t == null) {
      await p.remove('token');
    } else {
      await p.setString('token', t);
    }
  }

  static Future<Map<String, String>> headers() async {
    final t = await getToken();
    return {'Authorization': 'Bearer $t'};
  }

  static Future<String?> signup(String u, String p) async {
    final r = await http.post(Uri.parse('$baseUrl/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': u, 'password': p}));
    if (r.statusCode == 200) {
      await saveToken(jsonDecode(r.body)['access_token']);
      return null;
    }
    return jsonDecode(r.body)['detail'].toString();
  }

  static Future<String?> login(String u, String p) async {
    final r = await http.post(Uri.parse('$baseUrl/login'),
        body: {'username': u, 'password': p});
    if (r.statusCode == 200) {
      await saveToken(jsonDecode(r.body)['access_token']);
      return null;
    }
    return jsonDecode(r.body)['detail'].toString();
  }

  static Future<List<dynamic>> feed() async {
    final r = await http.get(Uri.parse('$baseUrl/feed'),
        headers: await headers());
    if (r.statusCode != 200) throw Exception('feed failed');
    return jsonDecode(r.body);
  }

  static Future<Map<String, dynamic>> like(int id) async {
    final r = await http.post(Uri.parse('$baseUrl/posts/$id/like'),
        headers: await headers());
    return jsonDecode(r.body);
  }

  static Future<List<dynamic>> comments(int id) async {
    final r = await http.get(Uri.parse('$baseUrl/posts/$id/comments'),
        headers: await headers());
    return jsonDecode(r.body);
  }

  static Future<void> addComment(int id, String text) async {
    final h = await headers();
    h['Content-Type'] = 'application/json';
    await http.post(Uri.parse('$baseUrl/posts/$id/comments'),
        headers: h, body: jsonEncode({'text': text}));
  }class CommentsPage extends StatefulWidget {
  final int postId;
  const CommentsPage({super.key, required this.postId});
  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  late Future<List<dynamic>> future = Api.comments(widget.postId);
  final c = TextEditingController();

  Future<void> send() async {
    if (c.text.trim().isEmpty) return;
    await Api.addComment(widget.postId, c.text.trim());
    c.clear();
    setState(() => future = Api.comments(widget.postId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: Column(children: [
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: future,
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return ListView(children: [
                for (final x in snap.data!)
                  ListTile(
                      title: Text(x['username']), subtitle: Text(x['text'])),
              ]);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            Expanded(
                child: TextField(
                    controller: c,
                    decoration:
                        const InputDecoration(hintText: 'Comment likho'))),
            IconButton(onPressed: send, icon: const Icon(Icons.send)),
          ]),
        ),
      ]),
    );
  }
}

  static Future<bool> createPost(String path, String caption) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/posts'));
    req.headers.addAll(await headers());
    req.fields['caption'] = caption;
    req.files.add(await http.MultipartFile.fromPath('image', path));
    final res = await req.send();
    return res.statusCode == 200;
  }
}
