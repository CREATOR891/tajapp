
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const navy=Color(0xFF071426), navy2=Color(0xFF0B1D34), blue=Color(0xFF1677FF), cyan=Color(0xFF42C8F5), lightBg=Color(0xFFF3F7FC), drawerLightBg=Color(0xFFF8FBFF);
Future<void> main() async { WidgetsFlutterBinding.ensureInitialized(); runApp(const TajApp()); }

class BrandMark extends StatelessWidget {
 final double size;
 const BrandMark({super.key, this.size=40});
 @override
 Widget build(BuildContext context) => SizedBox(
   width:size, height:size,
   child: DecoratedBox(
     decoration: BoxDecoration(
       borderRadius: BorderRadius.circular(size*.28),
       gradient: const LinearGradient(
         begin: Alignment.topLeft, end: Alignment.bottomRight,
         colors:[Color(0xFF43D7F5), Color(0xFF1677FF), Color(0xFF123B9A)],
       ),
       boxShadow:[BoxShadow(color:Color(0x5536BDF5),blurRadius: size*.22,spreadRadius: size*.015)],
     ),
     child: Center(child: Transform.rotate(
       angle: .785398,
       child: Container(
         width:size*.48,height:size*.48,
         decoration: BoxDecoration(
           borderRadius: BorderRadius.circular(size*.10),
           border: Border.all(color:Colors.white,width:size*.075),
         ),
         child: Center(child: Container(
           width:size*.18,height:size*.18,
           decoration: BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(size*.04)),
         )),
       ),
     )),
   ),
 );
}


class TajApp extends StatefulWidget {
  const TajApp({super.key});
  @override
  State<TajApp> createState() => _TajAppState();
}

class _TajAppState extends State<TajApp> {
  bool dark = true, ready = false, entered = false;
  String lang = 'RU', page = 'Главная', id = 'TAJ-824619';
  final Set<String> favorites = {};

  @override
  void initState() {
    super.initState();
    _loadLocalState();
  }

  Future<void> _loadLocalState() async {
    final p = await SharedPreferences.getInstance();
    var v = p.getString('taj_id');
    if (v == null) {
      v = 'TAJ-${100000 + Random().nextInt(899999)}';
      await p.setString('taj_id', v);
    }
    if (!mounted) return;
    setState(() {
      id = v!;
      entered = p.getBool('taj_entered') ?? false;
      dark = p.getBool('taj_dark') ?? true;
      lang = p.getString('taj_lang') ?? 'RU';
      ready = true;
    });
  }

  Future<void> _enter() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('taj_entered', true);
    if (mounted) setState(() => entered = true);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'TAJ APP',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: dark ? Brightness.dark : Brightness.light),
      scaffoldBackgroundColor: dark ? navy : lightBg,
      fontFamily: 'Roboto',
    ),
    home: !ready
      ? const Scaffold(backgroundColor: navy, body: Center(child: CircularProgressIndicator(color: cyan)))
      : entered
        ? TajHome(
            dark: dark, lang: lang, page: page, id: id, favorites: favorites,
            onPage: (v) => setState(() => page = v),
            onTheme: () async {
              final next = !dark;
              setState(() => dark = next);
              (await SharedPreferences.getInstance()).setBool('taj_dark', next);
            },
            onLang: () async {
              final next = lang == 'RU' ? 'TJ' : lang == 'TJ' ? 'EN' : 'RU';
              setState(() => lang = next);
              (await SharedPreferences.getInstance()).setString('taj_lang', next);
            },
            onFavorite: (v) => setState(() => favorites.contains(v) ? favorites.remove(v) : favorites.add(v)),
          )
        : TajEntryFlow(
            initialLang: lang,
            onLanguage: (v) async {
              setState(() => lang = v);
              (await SharedPreferences.getInstance()).setString('taj_lang', v);
            },
            onEnter: _enter,
          ),
  );
}

/// Animated first-launch welcome and sign-in experience.
/// Authentication is currently a front-end prototype until a real auth backend is connected.
class TajEntryFlow extends StatefulWidget {
  final String initialLang;
  final ValueChanged<String> onLanguage;
  final VoidCallback onEnter;
  const TajEntryFlow({super.key, required this.initialLang, required this.onLanguage, required this.onEnter});

  @override
  State<TajEntryFlow> createState() => _TajEntryFlowState();
}

class _TajEntryFlowState extends State<TajEntryFlow> with SingleTickerProviderStateMixin {
  late final AnimationController motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool showAuth = false, createAccount = false, obscure = true, busy = false;
  String lang = 'RU';

  Color get muted => const Color(0xFF9DB2CF);

  @override
  void initState() {
    super.initState();
    lang = widget.initialLang;
  }

  @override
  void dispose() {
    motion.dispose();
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  String tr(String ru, String tj, String en) => lang == 'TJ' ? tj : lang == 'EN' ? en : ru;

  Future<void> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() => busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Это демонстрационный вход. Для реальных аккаунтов нужно подключить сервер авторизации.')),
    );
    widget.onEnter();
  }

  Widget languageChip(String value, String label) {
    final selected = lang == value;
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: () {
        setState(() => lang = value);
        widget.onLanguage(value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? cyan.withOpacity(.18) : Colors.white.withOpacity(.045),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: selected ? cyan.withOpacity(.75) : Colors.white24),
        ),
        child: Text(label, style: TextStyle(color: selected ? Colors.white : muted, fontSize: 11, fontWeight: FontWeight.w800)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navy,
      body: Stack(
        children: [
          Positioned(top: -130, right: -100, child: Container(width: 330, height: 330, decoration: BoxDecoration(shape: BoxShape.circle, color: blue.withOpacity(.18)))),
          Positioned(bottom: -170, left: -110, child: Container(width: 360, height: 360, decoration: BoxDecoration(shape: BoxShape.circle, color: cyan.withOpacity(.12)))),
          SafeArea(
            child: AnimatedBuilder(
              animation: motion,
              builder: (context, child) => Opacity(
                opacity: motion.value,
                child: Transform.translate(offset: Offset(0, 22 * (1 - motion.value)), child: child),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            languageChip('TJ', 'TJ'),
                            const SizedBox(width: 7),
                            languageChip('RU', 'RU'),
                            const SizedBox(width: 7),
                            languageChip('EN', 'EN'),
                          ],
                        ),
                        const SizedBox(height: 30),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 420),
                          transitionBuilder: (child, animation) => FadeTransition(
                            opacity: animation,
                            child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, .08), end: Offset.zero).animate(animation), child: child),
                          ),
                          child: showAuth ? _authPanel() : _welcomePanel(),
                        ),
                        const SizedBox(height: 22),
                        if (!showAuth)
                          TextButton(
                            onPressed: widget.onEnter,
                            child: Text(tr('Продолжить без аккаунта', 'Бе ҳисоб идома додан', 'Continue as guest'), style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                          ),
                        const SizedBox(height: 10),
                        Text('TAJ APP  •  TAJIKISTAN', textAlign: TextAlign.center, style: TextStyle(color: muted.withOpacity(.65), fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcomePanel() => Column(
    key: const ValueKey('welcome'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 10),
      Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: .72, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF173F83), Color(0xFF0A91B5)]),
              boxShadow: [BoxShadow(color: cyan.withOpacity(.28), blurRadius: 42, spreadRadius: 2)],
            ),
            child: const BrandMark(size: 92),
          ),
        ),
      ),
      const SizedBox(height: 30),
      const Text('TAJ APP', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 4)),
      const SizedBox(height: 10),
      Text(
        tr('Всё для твоей жизни — в одном приложении', 'Ҳама чиз барои зиндагии ту — дар як барнома', 'Everything for everyday life — in one app'),
        textAlign: TextAlign.center,
        style: TextStyle(color: muted, fontSize: 15, height: 1.5),
      ),
      const SizedBox(height: 30),
      _feature(Icons.local_taxi_rounded, 'TAJ TAXI', tr('Поездки по городу', 'Сафар дар шаҳр', 'City rides')),
      _feature(Icons.restaurant_rounded, 'BomazaXrak', tr('Рестораны и любимая еда', 'Тарабхонаҳо ва ғизои дӯстдошта', 'Restaurants and food')),
      _feature(Icons.delivery_dining_rounded, 'TAJ DELIVERY', tr('Доставка до двери', 'Расонидан то дар', 'Doorstep delivery')),
      _feature(Icons.storefront_rounded, 'TAJ MARKET', tr('Покупки и магазины', 'Харид ва мағозаҳо', 'Shopping and stores')),
      const SizedBox(height: 28),
      SizedBox(
        height: 56,
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: cyan, foregroundColor: navy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
          onPressed: () => setState(() { showAuth = true; createAccount = false; }),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(tr('Начать', 'Оғоз кардан', 'Get started'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_rounded),
          ]),
        ),
      ),
    ],
  );

  Widget _feature(IconData icon, String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(.055), borderRadius: BorderRadius.circular(17), border: Border.all(color: Colors.white.withOpacity(.09))),
      child: Row(children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: cyan.withOpacity(.15), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: cyan, size: 21)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
          const SizedBox(height: 3),
          Text(subtitle, style: TextStyle(color: muted, fontSize: 11)),
        ])),
        Icon(Icons.arrow_outward_rounded, color: muted, size: 16),
      ]),
    ),
  );

  Widget _authPanel() => Form(
    key: formKey,
    child: Column(
      key: const ValueKey('auth'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IconButton(
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.zero,
          onPressed: () => setState(() => showAuth = false),
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(createAccount ? tr('Создать аккаунт', 'Сохтани ҳисоб', 'Create account') : tr('С возвращением', 'Хуш омадед', 'Welcome back'), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(tr('Войди в TAJ APP и пользуйся сервисами', 'Ба TAJ APP ворид шав ва аз хизматрасониҳо истифода бар', 'Sign in to use TAJ APP services'), style: TextStyle(color: muted, fontSize: 13)),
        const SizedBox(height: 24),
        if (createAccount) _authField(name, tr('Имя', 'Ном', 'Name'), Icons.person_outline, validator: (v) => (v == null || v.trim().length < 2) ? tr('Укажи имя', 'Номро ворид кун', 'Enter your name') : null),
        _authField(email, 'Email', Icons.mail_outline, validator: (v) => (v == null || !v.contains('@')) ? tr('Проверь email', 'Email-ро санҷ', 'Enter a valid email') : null),
        const SizedBox(height: 12),
        TextFormField(
          controller: password,
          obscureText: obscure,
          style: const TextStyle(color: Colors.white),
          validator: (v) => (v == null || v.length < 6) ? tr('Минимум 6 символов', 'Ҳадди ақал 6 аломат', 'At least 6 characters') : null,
          decoration: InputDecoration(
            labelText: tr('Пароль', 'Рамз', 'Password'),
            labelStyle: TextStyle(color: muted),
            prefixIcon: const Icon(Icons.lock_outline, color: cyan),
            suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: muted)),
            filled: true, fillColor: Colors.white.withOpacity(.06),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: cyan)),
            errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
            focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 54,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cyan, foregroundColor: navy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: busy ? null : submit,
            child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: navy)) : Text(createAccount ? tr('Зарегистрироваться', 'Бақайд гирифтан', 'Create account') : tr('Войти', 'Ворид шудан', 'Sign in'), style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => setState(() { createAccount = !createAccount; formKey.currentState?.reset(); }),
          child: Text(createAccount ? tr('Уже есть аккаунт? Войти', 'Аллакай ҳисоб дорӣ? Ворид шав', 'Already registered? Sign in') : tr('Нет аккаунта? Создать', 'Ҳисоб надорӣ? Сохтан', 'No account? Create one'), style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        Text(tr('Пока это экран-прототип. Настоящая регистрация и вход заработают после подключения защищённой авторизации.', 'Ин ҳоло намунаи экран аст. Бақайдгирӣ ва воридшавии воқеӣ пас аз пайваст кардани низоми муҳофизатшуда фаъол мешаванд.', 'This is currently a UI prototype. Real sign-in requires a secure authentication backend.'), textAlign: TextAlign.center, style: TextStyle(color: muted.withOpacity(.75), fontSize: 10, height: 1.4)),
      ],
    ),
  );

  Widget _authField(TextEditingController controller, String label, IconData icon, {String? Function(String?)? validator}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label, labelStyle: TextStyle(color: muted),
        prefixIcon: Icon(icon, color: cyan),
        filled: true, fillColor: Colors.white.withOpacity(.06),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: cyan)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
      ),
    ),
  );
}

class TajHome extends StatefulWidget {
 final bool dark; final String lang,page,id; final Set<String> favorites; final ValueChanged<String> onPage; final VoidCallback onTheme,onLang; final ValueChanged<String> onFavorite;
 const TajHome({super.key,required this.dark,required this.lang,required this.page,required this.id,required this.favorites,required this.onPage,required this.onTheme,required this.onLang,required this.onFavorite});
 @override State<TajHome> createState()=>_TajHomeState();
}
class _TajHomeState extends State<TajHome> with SingleTickerProviderStateMixin {
 bool splash=true; late final AnimationController anim=AnimationController(vsync:this,duration:const Duration(milliseconds:2500))..forward();
 final search=TextEditingController();
 final tabs=['Главная','Карта','Заказы','Сообщения','Профиль'];
 final services=<String,IconData>{'TAJ TAXI':Icons.local_taxi_outlined,'BomazaXrak':Icons.restaurant_outlined,'TAJ DELIVERY':Icons.delivery_dining,'TAJ MARKET':Icons.storefront_outlined,'TAJ SERVICES':Icons.handyman_outlined,'TAJ PAY':Icons.account_balance_wallet_outlined,'TAJ SPORT':Icons.sports_soccer_outlined};
 Color get ink=>widget.dark?Colors.white:const Color(0xFF10213C);
 Color get muted=>widget.dark?const Color(0xFF9FB2CC):const Color(0xFF65758D);
 Color get surface=>widget.dark?const Color(0xFF10243E):Colors.white;
 Color get line=>widget.dark?Colors.white12:const Color(0xFFE0E8F2);
 @override void initState(){super.initState();Timer(const Duration(milliseconds:2900),(){if(mounted)setState(()=>splash=false);});}
 @override void dispose(){anim.dispose();search.dispose();super.dispose();}
 void say(String s){ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(content:Text(s),behavior:SnackBarBehavior.floating,backgroundColor:const Color(0xFF12375B)));}
 void go(String p){Navigator.pop(context);widget.onPage(p);}
 @override Widget build(BuildContext context){final ix=tabs.indexOf(widget.page);return Stack(children:[
 Scaffold(drawer:_drawer(),appBar:AppBar(elevation:0,scrolledUnderElevation:0,backgroundColor:widget.dark?navy:lightBg,surfaceTintColor:Colors.transparent,leading:Builder(builder:(c)=>IconButton(onPressed:()=>Scaffold.of(c).openDrawer(),icon:Icon(Icons.grid_view_rounded,color:ink,size:22))),titleSpacing:0,title:Row(children:[const BrandMark(size:31),const SizedBox(width:9),Text('TAJ',style:TextStyle(color:ink,fontWeight:FontWeight.w900,letterSpacing:1.2,fontSize:17)),const Text(' APP',style:TextStyle(color:cyan,fontWeight:FontWeight.w900,letterSpacing:1.2,fontSize:17))]),actions:[TextButton(onPressed:widget.onLang,child:Text(widget.lang,style:TextStyle(color:ink,fontWeight:FontWeight.w800,fontSize:11))),IconButton(onPressed:()=>widget.onPage('TAJ NOTIFICATIONS'),icon:Icon(Icons.notifications_none_rounded,color:ink))]),body:AnimatedSwitcher(duration:const Duration(milliseconds:260),child:_body(key:ValueKey(widget.page))),bottomNavigationBar:NavigationBar(height:68,elevation:0,backgroundColor:surface,indicatorColor:cyan.withOpacity(.16),labelBehavior:NavigationDestinationLabelBehavior.alwaysShow,selectedIndex:ix<0?0:ix,onDestinationSelected:(i)=>widget.onPage(tabs[i]),destinations:const[NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home_rounded),label:'Главная'),NavigationDestination(icon:Icon(Icons.map_outlined),selectedIcon:Icon(Icons.map_rounded),label:'Карта'),NavigationDestination(icon:Icon(Icons.receipt_long_outlined),selectedIcon:Icon(Icons.receipt_long_rounded),label:'Заказы'),NavigationDestination(icon:Icon(Icons.chat_bubble_outline_rounded),selectedIcon:Icon(Icons.chat_rounded),label:'Чаты'),NavigationDestination(icon:Icon(Icons.person_outline_rounded),selectedIcon:Icon(Icons.person_rounded),label:'Профиль')])),
 if(splash) Positioned.fill(child:AnimatedBuilder(animation:anim,builder:(context,child)=>Opacity(opacity:1,child:Container(color:navy,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Transform.scale(scale:.75+.25*anim.value,child:Opacity(opacity:anim.value,child:const BrandMark(size:132))),const SizedBox(height:22),Opacity(opacity:anim.value,child:const Text('TAJ APP',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:27,letterSpacing:3))),const SizedBox(height:8),const Text('Всё нужное — в одном приложении',style:TextStyle(color:Color(0xFF9DB7D7),fontSize:13)),const SizedBox(height:30),SizedBox(width:112,child:LinearProgressIndicator(value:anim.value,minHeight:3,color:cyan,backgroundColor:Colors.white12))])))))),
 ]);}
 Widget _drawer()=>Drawer(backgroundColor:widget.dark?navy2:drawerLightBg,child:SafeArea(child:Column(children:[Padding(padding:const EdgeInsets.all(18),child:Row(children:[const BrandMark(size:52),const SizedBox(width:12),Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('TAJ APP',style:TextStyle(color:ink,fontSize:19,fontWeight:FontWeight.w900,letterSpacing:1)),Text('Твоя цифровая экосистема',style:TextStyle(color:muted,fontSize:11))])])),Divider(color:line),ListTile(leading:const CircleAvatar(backgroundColor:Color(0x223EC5FF),child:Icon(Icons.person,color:cyan)),title:const Text('Мой аккаунт'),subtitle:Text(widget.id),onTap:()=>go('TAJ ACCOUNT')),Divider(color:line),Expanded(child:ListView(children:[_mi('TAJ FAVORITES',Icons.favorite_outline),_mi('TAJ NOTIFICATIONS',Icons.notifications_none),_mi('TAJ SUPPORT',Icons.support_agent),_mi('TAJ COMPLAINTS',Icons.report_gmailerrorred_outlined),_mi('TAJ FEEDBACK',Icons.rate_review_outlined),_mi('TAJ SETTINGS',Icons.settings_outlined),_mi('TAJ ABOUT',Icons.info_outline)])),ListTile(leading:const Icon(Icons.brightness_6_outlined,color:cyan),title:Text(widget.dark?'Светлая тема':'Тёмная тема'),onTap:(){Navigator.pop(context);widget.onTheme();}),ListTile(leading:const Icon(Icons.translate,color:cyan),title:Text('Язык: ${widget.lang}'),onTap:(){Navigator.pop(context);widget.onLang();}),Padding(padding:const EdgeInsets.all(16),child:Text('TAJ APP • DEMO 1.0',style:TextStyle(color:muted,fontSize:10,letterSpacing:1)))])));
 Widget _mi(String t,IconData i)=>ListTile(leading:Icon(i,color:cyan),title:Text(t,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)),trailing:const Icon(Icons.chevron_right),onTap:()=>go(t));
 Widget _body({Key? key}){switch(widget.page){case 'Главная':return _home(key);case 'Профиль':case 'TAJ ACCOUNT':return _account(key);case 'TAJ MARKET':return _market(key);case 'TAJ SPORT':return _sport(key);case 'TAJ COMPLAINTS':return _complaints(key);case 'TAJ SUPPORT':return _support(key);case 'TAJ FEEDBACK':return _feedback(key);case 'TAJ FAVORITES':return _favorites(key);case 'TAJ NOTIFICATIONS':return _notifications(key);case 'TAJ SETTINGS':return _settings(key);case 'TAJ ABOUT':return _simple(key,'TAJ APP','Единая цифровая экосистема.',Icons.apps);case 'Карта':return _simple(key,'TAJ MAP','Демонстрационная карта и точки интереса.',Icons.map);case 'Заказы':return _simple(key,'Мои заказы','Здесь будут поездки, доставки и покупки.',Icons.receipt_long);case 'Сообщения':return _simple(key,'TAJ CHAT','Демонстрационные диалоги.',Icons.chat);default:return _service(key,widget.page);}}
 Widget _glass(Widget child) => Container(decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(19), border: Border.all(color: line), boxShadow: [BoxShadow(color: Colors.black.withOpacity(widget.dark ? .13 : .045), blurRadius: 18, offset: const Offset(0, 7))]), child: child);
 Widget _title(String s) => Text(s, style: TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.3));
 Widget _home(Key? key) => ListView(
    key: key,
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
    children: [
      Row(
        children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ДОБРО ПОЖАЛОВАТЬ', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            const SizedBox(height: 5),
            Text('Салом! 👋', style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text('Что планируем сегодня?', style: TextStyle(color: muted, fontSize: 13)),
          ])),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => widget.onPage('Профиль'),
            child: Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: blue.withOpacity(.13),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: cyan.withOpacity(.25)),
              ),
              child: const Icon(Icons.person_rounded, color: cyan, size: 25),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      _glass(TextField(
        controller: search,
        style: TextStyle(color: ink, fontSize: 14),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search_rounded, color: cyan),
          hintText: 'Найти сервис, магазин или товар',
          hintStyle: TextStyle(color: muted, fontSize: 12),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
        ),
        onSubmitted: (v) => widget.onPage(v.toLowerCase().contains('спорт') ? 'TAJ SPORT' : 'TAJ MARKET'),
      )),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF123C82), Color(0xFF087FAE), Color(0xFF12A6B5)],
          ),
          boxShadow: [BoxShadow(color: const Color(0xFF087FAE).withOpacity(.22), blurRadius: 24, offset: const Offset(0, 12))],
        ),
        child: Stack(children: [
          Positioned(right: -18, top: -22, child: Icon(Icons.bubble_chart_rounded, size: 142, color: Colors.white.withOpacity(.08))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withOpacity(.14), borderRadius: BorderRadius.circular(30)), child: const Text('ОДНО ПРИЛОЖЕНИЕ', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2))),
              const Spacer(), const BrandMark(size: 31),
            ]),
            const SizedBox(height: 19),
            const Text('Твой город.\nТвои возможности.', style: TextStyle(color: Colors.white, fontSize: 26, height: 1.12, fontWeight: FontWeight.w900, letterSpacing: -.5)),
            const SizedBox(height: 9),
            Text('Сервисы для жизни — собраны в TAJ APP.', style: TextStyle(color: Colors.white.withOpacity(.78), fontSize: 12)),
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF123C82), padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
              onPressed: () => widget.onPage('TAJ MARKET'),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('Открыть TAJ MARKET', style: TextStyle(fontWeight: FontWeight.w800)), SizedBox(width: 8), Icon(Icons.arrow_forward_rounded, size: 16)]),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 26),
      Row(children: [_title('Сервисы'), const Spacer(), Text('ВСЕ В ОДНОМ МЕСТЕ', style: TextStyle(color: muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .7))]),
      const SizedBox(height: 13),
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 11, mainAxisSpacing: 11, childAspectRatio: 2.05,
        children: services.entries.map((e) => InkWell(
          onTap: () => widget.onPage(e.key),
          borderRadius: BorderRadius.circular(18),
          child: _glass(Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: Row(children: [
              Container(width: 43, height: 43, decoration: BoxDecoration(color: cyan.withOpacity(.13), borderRadius: BorderRadius.circular(14)), child: Icon(e.value, color: cyan, size: 23)),
              const SizedBox(width: 10),
              Expanded(child: Text(e.key, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .1))),
              Icon(Icons.arrow_outward_rounded, color: muted, size: 14),
            ]),
          )),
        )).toList(),
      ),
      const SizedBox(height: 25),
      Row(children: [_title('Магазины TAJ MARKET'), const Spacer(), TextButton(onPressed: () => widget.onPage('TAJ MARKET'), child: const Text('Все'))]),
      const SizedBox(height: 4),
      SizedBox(height: 122, child: ListView(scrollDirection: Axis.horizontal, children: [
        _shop('TAJ TECH', Icons.devices_rounded),
        _shop('TAJ FASHION', Icons.checkroom_rounded),
        _shop('TAJ HOME STORE', Icons.chair_rounded),
        _shop('TAJ SPORT STORE', Icons.sports_basketball_rounded),
        _shop('TAJ KIDS', Icons.toys_rounded),
        _shop('TAJ BEAUTY', Icons.spa_rounded),
      ])),
      const SizedBox(height: 23),
      _title('Быстрый доступ'),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _quick('Избранное', Icons.favorite_outline_rounded, () => widget.onPage('TAJ FAVORITES'))),
        const SizedBox(width: 10),
        Expanded(child: _quick('Поддержка', Icons.support_agent_rounded, () => widget.onPage('TAJ SUPPORT'))),
      ]),
    ],
  );
 Widget _shop(String t,IconData i)=>Padding(padding:const EdgeInsets.only(right:9),child:InkWell(onTap:()=>widget.onPage('TAJ MARKET'),child:_glass(SizedBox(width:112,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(i,color:cyan),const Spacer(),Text(t,style:TextStyle(color:ink,fontSize:10,fontWeight:FontWeight.w800))]))))));
 Widget _quick(String t,IconData i,VoidCallback f)=>InkWell(onTap:f,child:_glass(Padding(padding:const EdgeInsets.all(15),child:Row(children:[Icon(i,color:cyan),const SizedBox(width:8),Text(t,style:TextStyle(color:ink,fontWeight:FontWeight.w700))]))));
 Widget _market(Key? key) => ListView(
    key: key,
    padding: const EdgeInsets.all(18),
    children: [
      Text('TAJ MARKET', style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w900)),
      Text('Общий маркетплейс TAJ APP', style: TextStyle(color: muted)),
      const SizedBox(height: 16),
      _glass(TextField(
        style: TextStyle(color: ink),
        decoration: InputDecoration(prefixIcon: Icon(Icons.search, color: muted), hintText: 'Найти товар или магазин', border: InputBorder.none),
      )),
      const SizedBox(height: 18),
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.45,
        children: [
          ('TAJ TECH', Icons.devices), ('TAJ FASHION', Icons.checkroom),
          ('TAJ HOME STORE', Icons.chair), ('TAJ SPORT STORE', Icons.sports),
          ('TAJ KIDS', Icons.toys), ('TAJ BEAUTY STORE', Icons.spa),
        ].map((item) => _glass(InkWell(
          onTap: () => say('${item.$1}: демо-каталог'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(item.$2, color: cyan, size: 28),
                Text(item.$1, style: TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 12)),
              ],
            ),
          ),
        ))).toList(),
      ),
      const SizedBox(height: 20),
      _title('Популярные товары'),
      ...['Смартфоны и гаджеты', 'Одежда и аксессуары', 'Товары для дома'].map((s) => _glass(ListTile(
        leading: const Icon(Icons.shopping_bag_outlined, color: cyan),
        title: Text(s, style: TextStyle(color: ink)),
        subtitle: Text('Демонстрационный каталог', style: TextStyle(color: muted)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => say('Каталог: $s'),
      ))),
    ],
  );
  Widget _sport(Key? key) => ListView(
    key: key,
    padding: const EdgeInsets.all(18),
    children: [
      Text('TAJ SPORT', style: TextStyle(color: ink, fontSize: 26, fontWeight: FontWeight.w900)),
      Text('Спорт, события и активный образ жизни', style: TextStyle(color: muted)),
      const SizedBox(height: 16),
      _glass(Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: [Color(0xFF123C75), Color(0xFF087B9D)]),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.emoji_events_outlined, color: Colors.white, size: 36),
            SizedBox(height: 10),
            Text('Твой спорт начинается здесь', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            Text('Клубы • тренеры • площадки • турниры', style: TextStyle(color: Color(0xFFBFEFFF))),
          ],
        ),
      )),
      const SizedBox(height: 20),
      _title('Виды спорта'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: ['Футбол', 'Баскетбол', 'Волейбол', 'Теннис', 'Фитнес', 'Плавание']
            .map((s) => ActionChip(
                  avatar: const Icon(Icons.sports, color: cyan, size: 17),
                  label: Text(s),
                  onPressed: () => say('$s — демо-раздел'),
                ))
            .toList(),
      ),
      const SizedBox(height: 18),
      ...['Спортивные клубы', 'Тренеры', 'Спортивные площадки', 'События и турниры', 'Расписание тренировок']
          .map((s) => _glass(ListTile(
                leading: const Icon(Icons.sports_outlined, color: cyan),
                title: Text(s, style: TextStyle(color: ink, fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => say('$s — демо'),
              ))),
    ],
  );
  Widget _account(Key? key) => ListView(
    key: key,
    padding: const EdgeInsets.all(18),
    children: [
      Text('TAJ ACCOUNT', style: TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 15),
      _glass(Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            CircleAvatar(radius: 39, backgroundColor: blue.withOpacity(.2), child: const Icon(Icons.person, color: cyan, size: 42)),
            const SizedBox(height: 12),
            Text('Пользователь TAJ', style: TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 18)),
            Text('@taj_user', style: TextStyle(color: muted)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cyan.withOpacity(.08),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: cyan.withOpacity(.2)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('YOUR TAJ ID', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 1)),
                        const SizedBox(height: 5),
                        Text(widget.id, style: TextStyle(color: ink, fontSize: 21, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => say('TAJ ID: ${widget.id}'), icon: const Icon(Icons.copy, color: cyan)),
                ],
              ),
            ),
            const Icon(Icons.qr_code_2, color: cyan, size: 72),
            Text('QR профиля • демо', style: TextStyle(color: muted, fontSize: 11)),
          ],
        ),
      )),
      const SizedBox(height: 15),
      ...['Редактировать профиль', 'Личные данные', 'Безопасность', 'История активности']
          .map((s) => _glass(ListTile(
                leading: const Icon(Icons.person_outline, color: cyan),
                title: Text(s, style: TextStyle(color: ink)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => say('$s — демо'),
              ))),
    ],
  );
 Widget _field(String l,String h,{int max=1})=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(maxLines:max,style:TextStyle(color:ink),decoration:InputDecoration(labelText:l,hintText:h,labelStyle:TextStyle(color:muted),hintStyle:TextStyle(color:muted,fontSize:12),filled:true,fillColor:widget.dark?Colors.white.withOpacity(.04):const Color(0xFFF3F7FC),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)))));
 Widget _complaints(Key? key)=>ListView(key:key,padding:const EdgeInsets.all(18),children:[Text('TAJ COMPLAINTS',style:TextStyle(color:ink,fontSize:23,fontWeight:FontWeight.w900)),Text('Жалобы на сервисы и качество обслуживания',style:TextStyle(color:muted)),const SizedBox(height:16),_glass(Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Создать жалобу',style:TextStyle(color:ink,fontWeight:FontWeight.w800,fontSize:17)),const SizedBox(height:12),_field('Сервис','Например, TAJ TAXI'),_field('Причина','Качество обслуживания / заказ / другое'),_field('Описание проблемы','Опишите ситуацию подробнее',max:3),OutlinedButton.icon(onPressed:()=>say('Добавление фото будет доступно позже'),icon:const Icon(Icons.attach_file),label:const Text('Добавить фото (демо)')),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>say('Демо: обращение отправлено'),icon:const Icon(Icons.send),label:const Text('Отправить обращение')))]))),const SizedBox(height:18),_title('История обращений'),...['Обращение #001 • На рассмотрении','Обращение #002 • Решена'].map((s)=>_glass(ListTile(leading:const Icon(Icons.assignment_outlined,color:cyan),title:Text(s,style:TextStyle(color:ink,fontWeight:FontWeight.w700)),subtitle:Text('Демонстрационная запись',style:TextStyle(color:muted)))))]);
 Widget _support(Key? key)=>ListView(key:key,padding:const EdgeInsets.all(18),children:[Text('TAJ SUPPORT',style:TextStyle(color:ink,fontSize:24,fontWeight:FontWeight.w900)),Text('Центр помощи и ответов',style:TextStyle(color:muted)),const SizedBox(height:14),...['Как оформить заказ?','Как изменить профиль?','Где найти TAJ ID?','Как отправить жалобу?'].map((s)=>_glass(ExpansionTile(title:Text(s,style:TextStyle(color:ink,fontWeight:FontWeight.w700)),iconColor:cyan,children:[Padding(padding:const EdgeInsets.all(15),child:Text('Демонстрационная справочная информация TAJ APP.',style:TextStyle(color:muted)))]))),FilledButton.icon(onPressed:()=>say('Демо-чат поддержки'),icon:const Icon(Icons.chat),label:const Text('Написать в поддержку'))]);
  Widget _feedback(Key? key) => ListView(
    key: key,
    padding: const EdgeInsets.all(18),
    children: [
      Text('TAJ FEEDBACK', style: TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 14),
      _glass(Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _field('Ваш отзыв или идея', 'Что можно улучшить?', max: 4),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => say('Спасибо! Отзыв сохранён в демо.'),
                child: const Text('Отправить отзыв'),
              ),
            ),
          ],
        ),
      )),
    ],
  );
 Widget _favorites(Key? key)=>ListView(key:key,padding:const EdgeInsets.all(18),children:[Text('TAJ FAVORITES',style:TextStyle(color:ink,fontSize:24,fontWeight:FontWeight.w900)),const SizedBox(height:14),if(widget.favorites.isEmpty)_empty('Пока ничего нет','Добавляй любимые товары и сервисы, чтобы найти их здесь.') else ...widget.favorites.map((s)=>_glass(ListTile(title:Text(s,style:TextStyle(color:ink)),trailing:IconButton(icon:const Icon(Icons.favorite,color:cyan),onPressed:()=>widget.onFavorite(s)))))]);
 Widget _notifications(Key? key)=>ListView(key:key,padding:const EdgeInsets.all(18),children:[Text('TAJ NOTIFICATIONS',style:TextStyle(color:ink,fontSize:22,fontWeight:FontWeight.w900)),const SizedBox(height:12),...['Добро пожаловать в TAJ APP','Новые предложения уже доступны','Профиль готов к настройке'].map((s)=>_glass(ListTile(leading:const Icon(Icons.notifications_active_outlined,color:cyan),title:Text(s,style:TextStyle(color:ink)),subtitle:Text('Только что • демо',style:TextStyle(color:muted)))))]);
  Widget _settings(Key? key) => ListView(
    key: key,
    padding: const EdgeInsets.all(18),
    children: [
      Text('TAJ SETTINGS', style: TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w900)),
      _glass(SwitchListTile(
        value: widget.dark,
        onChanged: (_) => widget.onTheme(),
        title: Text('Тёмная тема', style: TextStyle(color: ink)),
        secondary: const Icon(Icons.dark_mode_outlined, color: cyan),
      )),
      _glass(ListTile(
        leading: const Icon(Icons.translate, color: cyan),
        title: Text('Язык: ${widget.lang}', style: TextStyle(color: ink)),
        onTap: widget.onLang,
      )),
      _glass(ListTile(
        leading: const Icon(Icons.privacy_tip_outlined, color: cyan),
        title: Text('Конфиденциальность', style: TextStyle(color: ink)),
        onTap: () => say('Демо-раздел'),
      )),
    ],
  );
 Widget _service(Key? key,String name){final icon=services[name]??Icons.apps;return ListView(key:key,padding:const EdgeInsets.all(18),children:[_glass(Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:cyan,size:42),const SizedBox(height:12),Text(name,style:TextStyle(color:ink,fontSize:25,fontWeight:FontWeight.w900)),Text('Раздел экосистемы TAJ APP',style:TextStyle(color:muted))]))),const SizedBox(height:18),_title('Разделы'),...['Популярное','Категории','Мои заказы','История','Помощь'].map((s)=>_glass(ListTile(leading:Icon(icon,color:cyan),title:Text(s,style:TextStyle(color:ink)),trailing:const Icon(Icons.chevron_right),onTap:()=>say('$s — демонстрационный экран')))),if(name=='TAJ TAXI')FilledButton.icon(onPressed:()=>say('Заказ поездки — демо'),icon:const Icon(Icons.near_me),label:const Text('Заказать такси'))]);}
 Widget _simple(Key? key,String title,String sub,IconData icon)=>ListView(key:key,padding:const EdgeInsets.all(20),children:[const SizedBox(height:20),Icon(icon,color:cyan,size:60),const SizedBox(height:16),Text(title,textAlign:TextAlign.center,style:TextStyle(color:ink,fontSize:24,fontWeight:FontWeight.w900)),Text(sub,textAlign:TextAlign.center,style:TextStyle(color:muted)),const SizedBox(height:20),_empty('Демонстрационный раздел','Интерфейс подготовлен. Реальные данные и интеграции добавим позже.')]);
  Widget _empty(String a, String b) => _glass(Padding(
    padding: const EdgeInsets.all(22),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, color: cyan, size: 38),
        const SizedBox(height: 10),
        Text(a, textAlign: TextAlign.center, style: TextStyle(color: ink, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(b, textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
      ],
    ),
  ));
}
