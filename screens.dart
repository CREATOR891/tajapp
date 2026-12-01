import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'i18n.dart';

final sb = Supabase.instance.client;
String get uid => sb.auth.currentUser!.id;
typedef Rec = Map<String, dynamic>;

List<Rec> rows(dynamic d) => List<Rec>.from(d as List);
void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
String catName(Rec c) => (c['name_${T.lang.value}'] ?? c['name_ru']).toString();
Future<List<Rec>> loadCats() async =>
    rows(await sb.from('categories').select().order('sort'));
String money(dynamic p, dynamic cur) =>
    p == null ? '—' : '${(p as num).toStringAsFixed(0)} ${cur == 'TJS' ? 'с.' : cur}';

// ---------------------------------------------------------------- auth

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: sb.auth.onAuthStateChange,
        builder: (_, __) =>
            sb.auth.currentSession == null ? const AuthScreen() : const HomeShell(),
      );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  final name = TextEditingController();
  bool reg = false, busy = false;

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      if (reg) {
        final r = await sb.auth.signUp(
            email: email.text.trim(),
            password: pass.text,
            data: {'name': name.text.trim()});
        if (r.session == null && mounted) {
          toast(context, 'Check your email to confirm the account');
        }
      } else {
        await sb.auth.signInWithPassword(
            email: email.text.trim(), password: pass.text);
      }
    } on AuthException catch (e) {
      if (mounted) toast(context, e.message);
    } catch (e) {
      if (mounted) toast(context, '${T.t('error')}: $e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('SuperApp TJ',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                LangPicker(onChanged: () => setState(() {})),
                const SizedBox(height: 16),
                if (reg)
                  TextField(
                      controller: name,
                      decoration: InputDecoration(labelText: T.t('name'))),
                TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: T.t('email'))),
                TextField(
                    controller: pass,
                    obscureText: true,
                    decoration: InputDecoration(labelText: T.t('password'))),
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(reg ? T.t('register') : T.t('login'))),
                TextButton(
                    onPressed: () => setState(() => reg = !reg),
                    child: Text(reg ? T.t('have_account') : T.t('no_account'))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class LangPicker extends StatelessWidget {
  final VoidCallback? onChanged;
  const LangPicker({super.key, this.onChanged});
  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'ru', label: Text('RU')),
          ButtonSegment(value: 'tg', label: Text('TJ')),
          ButtonSegment(value: 'en', label: Text('EN')),
        ],
        selected: {T.lang.value},
        onSelectionChanged: (s) {
          T.lang.value = s.first;
          if (sb.auth.currentUser != null) {
            sb
                .from('profiles')
                .update({'lang': s.first})
                .eq('id', uid)
                .then((_) {})
                .catchError((_) {});
          }
          onChanged?.call();
        },
      );
}

// ---------------------------------------------------------------- shell

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0, refresh = 0;

  @override
  void initState() {
    super.initState();
    sb.from('profiles').select('lang').eq('id', uid).maybeSingle().then((p) {
      final l = p?['lang'];
      if (l is String && l != T.lang.value) T.lang.value = l;
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdsPage(refresh: refresh),
      SellPage(onDone: () => setState(() {
            tab = 0;
            refresh++;
          })),
      const ChatsPage(),
      const AlertsPage(),
      const ProfilePage(),
    ];
    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.storefront_outlined), label: T.t('ads')),
          NavigationDestination(icon: const Icon(Icons.add_circle_outline), label: T.t('sell')),
          NavigationDestination(icon: const Icon(Icons.chat_bubble_outline), label: T.t('chats')),
          NavigationDestination(icon: const Icon(Icons.notifications_none), label: T.t('alerts')),
          NavigationDestination(icon: const Icon(Icons.person_outline), label: T.t('profile')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- ads

class AdsPage extends StatefulWidget {
  final int refresh;
  const AdsPage({super.key, this.refresh = 0});
  @override
  State<AdsPage> createState() => _AdsPageState();
}

class _AdsPageState extends State<AdsPage> {
  List<Rec> cats = [];
  int? cat;
  final q = TextEditingController();
  late Future<List<Rec>> ads;

  @override
  void initState() {
    super.initState();
    loadCats().then((v) {
      if (mounted) setState(() => cats = v);
    });
    ads = fetch();
  }

  @override
  void didUpdateWidget(AdsPage old) {
    super.didUpdateWidget(old);
    if (old.refresh != widget.refresh) reload();
  }

  Future<List<Rec>> fetch() async {
    var f = sb.from('ads').select().eq('status', 'active');
    if (cat != null) f = f.eq('category_id', cat!);
    final t = q.text.trim();
    if (t.isNotEmpty) f = f.ilike('title', '%$t%');
    return rows(await f
        .order('is_vip', ascending: false)
        .order('created_at', ascending: false)
        .limit(60));
  }

  void reload() => setState(() => ads = fetch());

  Future<void> saveSearch() async {
    final t = q.text.trim();
    String label = t;
    if (label.isEmpty && cat != null) {
      label = catName(cats.firstWhere((c) => c['id'] == cat));
    }
    try {
      await sb.from('saved_searches').insert({
        'user_id': uid,
        'name': label.isEmpty ? T.t('all') : label,
        'query': t.isEmpty ? null : t,
        'category_id': cat,
      });
      if (mounted) toast(context, T.t('saved'));
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            controller: q,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => reload(),
            decoration: InputDecoration(
              hintText: T.t('search'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: T.t('save_search'),
                icon: const Icon(Icons.notifications_active_outlined),
                onPressed: saveSearch,
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                    label: Text(T.t('all')),
                    selected: cat == null,
                    onSelected: (_) {
                      cat = null;
                      reload();
                    }),
              ),
              for (final c in cats)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                      label: Text(catName(c)),
                      selected: cat == c['id'],
                      onSelected: (_) {
                        cat = c['id'] as int;
                        reload();
                      }),
                ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Rec>>(
            future: ads,
            builder: (_, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) return Center(child: Text('${T.t('error')}: ${s.error}'));
              final list = s.data!;
              if (list.isEmpty) return Center(child: Text(T.t('no_ads')));
              return RefreshIndicator(
                onRefresh: () async {
                  reload();
                  await ads;
                },
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => AdTile(ad: list[i]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class AdTile extends StatelessWidget {
  final Rec ad;
  final Widget? trailing;
  const AdTile({super.key, required this.ad, this.trailing});

  @override
  Widget build(BuildContext context) {
    final photos = List<String>.from(ad['photos'] ?? []);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        leading: SizedBox(
          width: 64,
          height: 64,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: photos.isEmpty
                ? const ColoredBox(color: Color(0x14000000), child: Icon(Icons.image_outlined))
                : Image.network(photos.first,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined)),
          ),
        ),
        title: Row(children: [
          Expanded(child: Text(ad['title'], maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (ad['is_vip'] == true)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Text('VIP', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
            ),
        ]),
        subtitle: Text('${money(ad['price'], ad['currency'])} · ${ad['city']}'),
        trailing: trailing,
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => AdDetail(ad: ad))),
      ),
    );
  }
}

class AdDetail extends StatefulWidget {
  final Rec ad;
  const AdDetail({super.key, required this.ad});
  @override
  State<AdDetail> createState() => _AdDetailState();
}

class _AdDetailState extends State<AdDetail> {
  bool fav = false;
  String seller = '';

  Rec get ad => widget.ad;
  bool get mine => ad['user_id'] == uid;

  @override
  void initState() {
    super.initState();
    sb.rpc('increment_views', params: {'p_ad': ad['id']}).then((_) {}).catchError((_) {});
    sb.from('favorites').select().eq('user_id', uid).eq('ad_id', ad['id']).maybeSingle().then((r) {
      if (mounted) setState(() => fav = r != null);
    }).catchError((_) {});
    sb.from('profiles').select('name').eq('id', ad['user_id']).maybeSingle().then((r) {
      if (mounted) setState(() => seller = (r?['name'] ?? '').toString());
    }).catchError((_) {});
  }

  Future<void> toggleFav() async {
    try {
      if (fav) {
        await sb.from('favorites').delete().eq('user_id', uid).eq('ad_id', ad['id']);
      } else {
        await sb.from('favorites').insert({'user_id': uid, 'ad_id': ad['id']});
      }
      if (mounted) setState(() => fav = !fav);
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> write() async {
    try {
      final ex = await sb
          .from('conversations')
          .select()
          .eq('ad_id', ad['id'])
          .eq('buyer_id', uid)
          .maybeSingle();
      final conv = ex ??
          await sb.from('conversations').insert({
            'ad_id': ad['id'],
            'buyer_id': uid,
            'seller_id': ad['user_id'],
          }).select().single();
      if (!mounted) return;
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ChatRoom(id: conv['id'] as String, title: ad['title'])));
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> report() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(T.t('report')),
        content: TextField(controller: reason, decoration: InputDecoration(labelText: T.t('reason'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(T.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(T.t('send'))),
        ],
      ),
    );
    if (ok == true && reason.text.trim().isNotEmpty) {
      try {
        await sb.from('reports').insert({
          'reporter_id': uid,
          'ad_id': ad['id'],
          'reason': reason.text.trim(),
        });
        if (mounted) toast(context, T.t('sent'));
      } catch (e) {
        if (mounted) toast(context, '$e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = List<String>.from(ad['photos'] ?? []);
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
            onPressed: toggleFav,
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border)),
        if (!mine)
          IconButton(onPressed: report, icon: const Icon(Icons.flag_outlined), tooltip: T.t('report')),
      ]),
      body: ListView(children: [
        if (photos.isNotEmpty)
          SizedBox(
            height: 260,
            child: PageView(children: [
              for (final p in photos)
                Image.network(p, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined)),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(money(ad['price'], ad['currency']),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(ad['title'], style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 6),
            Text('${ad['city']}${ad['district'] != null ? ', ${ad['district']}' : ''}',
                style: const TextStyle(color: Colors.grey)),
            const Divider(height: 28),
            Text(ad['description'] ?? ''),
            const Divider(height: 28),
            Text('${T.t('seller')}: $seller'),
            if (ad['phone'] != null) Text('${ad['phone']}'),
          ]),
        ),
      ]),
      bottomNavigationBar: mine
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                    onPressed: write,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(T.t('write'))),
              ),
            ),
    );
  }
}

class SellPage extends StatefulWidget {
  final VoidCallback onDone;
  const SellPage({super.key, required this.onDone});
  @override
  State<SellPage> createState() => _SellPageState();
}

class _SellPageState extends State<SellPage> {
  final title = TextEditingController();
  final desc = TextEditingController();
  final price = TextEditingController();
  final city = TextEditingController(text: 'Душанбе');
  final phone = TextEditingController();
  List<Rec> cats = [];
  int? cat;
  List<XFile> imgs = [];
  bool busy = false;

  @override
  void initState() {
    super.initState();
    loadCats().then((v) {
      if (mounted) setState(() => cats = v);
    });
  }

  Future<void> pick() async {
    final r = await ImagePicker().pickMultiImage(imageQuality: 70, maxWidth: 1280);
    if (r.isNotEmpty) setState(() => imgs = r.take(5).toList());
  }

  Future<void> publish() async {
    if (title.text.trim().length < 3 || cat == null) {
      toast(context, '${T.t('title')} / ${T.t('category')}');
      return;
    }
    setState(() => busy = true);
    try {
      final urls = <String>[];
      for (var i = 0; i < imgs.length; i++) {
        final path = '$uid/${DateTime.now().microsecondsSinceEpoch}_$i.jpg';
        await sb.storage.from('ad-photos').uploadBinary(
            path, await imgs[i].readAsBytes(),
            fileOptions: const FileOptions(contentType: 'image/jpeg'));
        urls.add(sb.storage.from('ad-photos').getPublicUrl(path));
      }
      await sb.from('ads').insert({
        'user_id': uid,
        'category_id': cat,
        'title': title.text.trim(),
        'description': desc.text.trim(),
        'price': double.tryParse(price.text.replaceAll(' ', '')),
        'city': city.text.trim().isEmpty ? 'Душанбе' : city.text.trim(),
        'phone': phone.text.trim().isEmpty ? null : phone.text.trim(),
        'photos': urls,
      });
      title.clear();
      desc.clear();
      price.clear();
      setState(() => imgs = []);
      if (mounted) toast(context, T.t('published'));
      widget.onDone();
    } catch (e) {
      if (mounted) toast(context, '${T.t('error')}: $e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        DropdownButtonFormField<int>(
          value: cat,
          decoration: InputDecoration(labelText: T.t('category')),
          items: [for (final c in cats) DropdownMenuItem(value: c['id'] as int, child: Text(catName(c)))],
          onChanged: (v) => setState(() => cat = v),
        ),
        TextField(controller: title, decoration: InputDecoration(labelText: T.t('title'))),
        TextField(
            controller: desc,
            maxLines: 4,
            decoration: InputDecoration(labelText: T.t('description'))),
        TextField(
            controller: price,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: T.t('price'))),
        TextField(controller: city, decoration: InputDecoration(labelText: T.t('city'))),
        TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: '+992')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            onPressed: pick,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text('${T.t('add_photos')} (${imgs.length}/5)')),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: busy ? null : publish,
            child: busy
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(T.t('publish'))),
      ]),
    );
  }
}

// ---------------------------------------------------------------- chats

class ChatsPage extends StatefulWidget {
  const ChatsPage({super.key});
  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage> {
  late Future<List<Rec>> list = load();

  Future<List<Rec>> load() async => rows(await sb
      .from('conversations')
      .select('*, ads(title)')
      .or('buyer_id.eq.$uid,seller_id.eq.$uid')
      .order('last_message_at', ascending: false));

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(children: [
        ListTile(
          title: Text(T.t('chats'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          trailing: IconButton(
              icon: const Icon(Icons.refresh), onPressed: () => setState(() => list = load())),
        ),
        Expanded(
          child: FutureBuilder<List<Rec>>(
            future: list,
            builder: (_, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) return Center(child: Text('${s.error}'));
              final l = s.data!;
              if (l.isEmpty) return Center(child: Text(T.t('empty')));
              return ListView.builder(
                itemCount: l.length,
                itemBuilder: (_, i) {
                  final c = l[i];
                  final t = (c['ads']?['title'] ?? '').toString();
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.chat_bubble_outline)),
                    title: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text((c['last_message'] ?? '').toString(),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ChatRoom(id: c['id'] as String, title: t))),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class ChatRoom extends StatefulWidget {
  final String id, title;
  const ChatRoom({super.key, required this.id, required this.title});
  @override
  State<ChatRoom> createState() => _ChatRoomState();
}

class _ChatRoomState extends State<ChatRoom> {
  final input = TextEditingController();
  late final Stream<List<Rec>> stream;

  @override
  void initState() {
    super.initState();
    stream = sb
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', widget.id)
        .order('created_at');
    sb
        .from('messages')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', widget.id)
        .neq('sender_id', uid)
        .isFilter('read_at', null)
        .then((_) {})
        .catchError((_) {});
  }

  Future<void> send() async {
    final t = input.text.trim();
    if (t.isEmpty) return;
    input.clear();
    try {
      await sb.from('messages').insert(
          {'conversation_id': widget.id, 'sender_id': uid, 'body': t});
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<Rec>>(
            stream: stream,
            builder: (_, s) {
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final m = s.data!.reversed.toList();
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(12),
                itemCount: m.length,
                itemBuilder: (_, i) {
                  final mine = m[i]['sender_id'] == uid;
                  final cs = Theme.of(context).colorScheme;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .75),
                      decoration: BoxDecoration(
                        color: mine ? cs.primary : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text('${m[i]['body']}',
                          style: TextStyle(color: mine ? cs.onPrimary : cs.onSurface)),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(children: [
              Expanded(
                  child: TextField(
                      controller: input,
                      onSubmitted: (_) => send(),
                      decoration: InputDecoration(
                          hintText: T.t('message'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(22))))),
              IconButton(onPressed: send, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- alerts

class AlertsPage extends StatelessWidget {
  const AlertsPage({super.key});

  Future<void> open(BuildContext context, Rec n) async {
    sb.from('notifications').update({'is_read': true}).eq('id', n['id']).then((_) {}).catchError((_) {});
    final data = Map<String, dynamic>.from(n['data'] ?? {});
    if (n['type'] == 'new_ad' && data['ad_id'] != null) {
      final ad = await sb.from('ads').select().eq('id', data['ad_id']).maybeSingle();
      if (ad != null && context.mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => AdDetail(ad: ad)));
      }
    } else if (n['type'] == 'message' && data['conversation_id'] != null) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ChatRoom(id: data['conversation_id'] as String, title: n['title'])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stream = sb
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return SafeArea(
      child: Column(children: [
        ListTile(
          title: Text(T.t('alerts'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          trailing: IconButton(
            tooltip: T.t('saved_searches'),
            icon: const Icon(Icons.manage_search),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const SavedSearchesPage())),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Rec>>(
            stream: stream,
            builder: (_, s) {
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final l = s.data!;
              if (l.isEmpty) return Center(child: Text(T.t('empty')));
              return ListView.builder(
                itemCount: l.length,
                itemBuilder: (_, i) {
                  final n = l[i];
                  final unread = n['is_read'] != true;
                  return ListTile(
                    leading: Icon(n['type'] == 'message' ? Icons.chat_bubble : Icons.local_offer,
                        color: unread ? Theme.of(context).colorScheme.primary : Colors.grey),
                    title: Text('${n['title']}',
                        style: TextStyle(fontWeight: unread ? FontWeight.w700 : FontWeight.w400)),
                    subtitle: Text('${n['body']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => open(context, n),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class SavedSearchesPage extends StatefulWidget {
  const SavedSearchesPage({super.key});
  @override
  State<SavedSearchesPage> createState() => _SavedSearchesPageState();
}

class _SavedSearchesPageState extends State<SavedSearchesPage> {
  late Future<List<Rec>> list = load();
  Future<List<Rec>> load() async => rows(await sb
      .from('saved_searches')
      .select()
      .eq('user_id', uid)
      .order('created_at', ascending: false));

  Future<void> add() async {
    final cats = await loadCats();
    if (!mounted) return;
    final kw = TextEditingController();
    final maxP = TextEditingController();
    int? cat;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(T.t('save_search')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: kw, decoration: InputDecoration(labelText: T.t('keywords'))),
            DropdownButtonFormField<int>(
              value: cat,
              decoration: InputDecoration(labelText: T.t('category')),
              items: [for (final c in cats) DropdownMenuItem(value: c['id'] as int, child: Text(catName(c)))],
              onChanged: (v) => setS(() => cat = v),
            ),
            TextField(
                controller: maxP,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: T.t('max_price'))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(T.t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(T.t('ok'))),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await sb.from('saved_searches').insert({
          'user_id': uid,
          'name': kw.text.trim().isEmpty ? T.t('all') : kw.text.trim(),
          'query': kw.text.trim().isEmpty ? null : kw.text.trim(),
          'category_id': cat,
          'price_max': double.tryParse(maxP.text),
        });
        setState(() => list = load());
      } catch (e) {
        if (mounted) toast(context, '$e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(T.t('saved_searches'))),
      floatingActionButton: FloatingActionButton(onPressed: add, child: const Icon(Icons.add)),
      body: FutureBuilder<List<Rec>>(
        future: list,
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final l = s.data ?? [];
          if (l.isEmpty) return Center(child: Text(T.t('empty')));
          return ListView.builder(
            itemCount: l.length,
            itemBuilder: (_, i) {
              final r = l[i];
              return SwitchListTile(
                title: Text('${r['name']}'),
                subtitle: Text(T.t('notify')),
                value: r['notify'] == true,
                secondary: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await sb.from('saved_searches').delete().eq('id', r['id']);
                    setState(() => list = load());
                  },
                ),
                onChanged: (v) async {
                  await sb.from('saved_searches').update({'notify': v}).eq('id', r['id']);
                  setState(() => list = load());
                },
              );
            },
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- profile

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<List<Rec>> mine = load();
  Future<List<Rec>> load() async => rows(await sb
      .from('ads')
      .select()
      .eq('user_id', uid)
      .order('created_at', ascending: false));

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(sb.auth.currentUser?.email ?? '', style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 12),
        Text(T.t('language')),
        const SizedBox(height: 6),
        LangPicker(onChanged: () => setState(() {})),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
              child: Text(T.t('my_ads'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() => mine = load())),
        ]),
        FutureBuilder<List<Rec>>(
          future: mine,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
            }
            final l = s.data ?? [];
            if (l.isEmpty) return Padding(padding: const EdgeInsets.all(16), child: Text(T.t('empty')));
            return Column(children: [
              for (final a in l)
                AdTile(
                  ad: a,
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'delete') {
                        await sb.from('ads').delete().eq('id', a['id']);
                      } else {
                        await sb.from('ads').update({'status': a['status'] == 'sold' ? 'active' : 'sold'}).eq('id', a['id']);
                      }
                      setState(() => mine = load());
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'sold', child: Text(T.t('sold'))),
                      PopupMenuItem(value: 'delete', child: Text(T.t('delete'))),
                    ],
                  ),
                ),
            ]);
          },
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
            onPressed: () => sb.auth.signOut(),
            icon: const Icon(Icons.logout),
            label: Text(T.t('logout'))),
      ]),
    );
  }
}
