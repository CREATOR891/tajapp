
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


class TajApp extends StatefulWidget { const TajApp({super.key}); @override State<TajApp> createState()=>_TajAppState(); }
class _TajAppState extends State<TajApp> {
 bool dark=true; String lang='RU', page='Главная', id='TAJ-824619'; final Set<String> favorites={};
 @override void initState(){super.initState();_loadId();}
 Future<void> _loadId() async {final p=await SharedPreferences.getInstance();var v=p.getString('taj_id');if(v==null){v='TAJ-${100000+Random().nextInt(899999)}';await p.setString('taj_id',v);}if(mounted)setState(()=>id=v!);}
 @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'TAJ APP',theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:blue,brightness:dark?Brightness.dark:Brightness.light),scaffoldBackgroundColor:dark?navy:const Color(0xFFF3F7FC)),home:TajHome(dark:dark,lang:lang,page:page,id:id,favorites:favorites,onPage:(v)=>setState(()=>page=v),onTheme:()=>setState(()=>dark=!dark),onLang:()=>setState(()=>lang=lang=='RU'?'TJ':lang=='TJ'?'EN':'RU'),onFavorite:(v)=>setState(()=>favorites.contains(v)?favorites.remove(v):favorites.add(v))));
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
 Scaffold(drawer:_drawer(),appBar:AppBar(backgroundColor:widget.dark?navy:lightBg,surfaceTintColor:Colors.transparent,leading:Builder(builder:(c)=>IconButton(onPressed:()=>Scaffold.of(c).openDrawer(),icon:Icon(Icons.menu_rounded,color:ink,size:27))),titleSpacing:0,title:Row(children:[const BrandMark(size:34),const SizedBox(width:8),Text('TAJ',style:TextStyle(color:ink,fontWeight:FontWeight.w900,letterSpacing:1)),const Text(' APP',style:TextStyle(color:cyan,fontWeight:FontWeight.w900,letterSpacing:1))]),actions:[TextButton(onPressed:widget.onLang,child:Text(widget.lang,style:TextStyle(color:ink,fontWeight:FontWeight.w800))),IconButton(onPressed:()=>widget.onPage('TAJ NOTIFICATIONS'),icon:Icon(Icons.notifications_none,color:ink))]),body:AnimatedSwitcher(duration:const Duration(milliseconds:240),child:_body(key:ValueKey(widget.page))),bottomNavigationBar:NavigationBar(backgroundColor:surface,indicatorColor:cyan.withOpacity(.15),selectedIndex:ix<0?0:ix,onDestinationSelected:(i)=>widget.onPage(tabs[i]),destinations:const[NavigationDestination(icon:Icon(Icons.home_outlined),label:'Главная'),NavigationDestination(icon:Icon(Icons.map_outlined),label:'Карта'),NavigationDestination(icon:Icon(Icons.receipt_long_outlined),label:'Заказы'),NavigationDestination(icon:Icon(Icons.chat_bubble_outline),label:'Чаты'),NavigationDestination(icon:Icon(Icons.person_outline),label:'Профиль')])),
 if(splash) Positioned.fill(child:AnimatedBuilder(animation:anim,builder:(context,child)=>Opacity(opacity:1,child:Container(color:navy,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Transform.scale(scale:.75+.25*anim.value,child:Opacity(opacity:anim.value,child:const BrandMark(size:132))),const SizedBox(height:22),Opacity(opacity:anim.value,child:const Text('TAJ APP',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:27,letterSpacing:3))),const SizedBox(height:8),const Text('Всё нужное — в одном приложении',style:TextStyle(color:Color(0xFF9DB7D7),fontSize:13)),const SizedBox(height:30),SizedBox(width:112,child:LinearProgressIndicator(value:anim.value,minHeight:3,color:cyan,backgroundColor:Colors.white12))])))))),
 ]);}
 Widget _drawer()=>Drawer(backgroundColor:widget.dark?navy2:drawerLightBg,child:SafeArea(child:Column(children:[Padding(padding:const EdgeInsets.all(18),child:Row(children:[const BrandMark(size:52),const SizedBox(width:12),Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('TAJ APP',style:TextStyle(color:ink,fontSize:19,fontWeight:FontWeight.w900,letterSpacing:1)),Text('Твоя цифровая экосистема',style:TextStyle(color:muted,fontSize:11))])])),Divider(color:line),ListTile(leading:const CircleAvatar(backgroundColor:Color(0x223EC5FF),child:Icon(Icons.person,color:cyan)),title:const Text('Мой аккаунт'),subtitle:Text(widget.id),onTap:()=>go('TAJ ACCOUNT')),Divider(color:line),Expanded(child:ListView(children:[_mi('TAJ FAVORITES',Icons.favorite_outline),_mi('TAJ NOTIFICATIONS',Icons.notifications_none),_mi('TAJ SUPPORT',Icons.support_agent),_mi('TAJ COMPLAINTS',Icons.report_gmailerrorred_outlined),_mi('TAJ FEEDBACK',Icons.rate_review_outlined),_mi('TAJ SETTINGS',Icons.settings_outlined),_mi('TAJ ABOUT',Icons.info_outline)])),ListTile(leading:const Icon(Icons.brightness_6_outlined,color:cyan),title:Text(widget.dark?'Светлая тема':'Тёмная тема'),onTap:(){Navigator.pop(context);widget.onTheme();}),ListTile(leading:const Icon(Icons.translate,color:cyan),title:Text('Язык: ${widget.lang}'),onTap:(){Navigator.pop(context);widget.onLang();}),Padding(padding:const EdgeInsets.all(16),child:Text('TAJ APP • DEMO 1.0',style:TextStyle(color:muted,fontSize:10,letterSpacing:1)))])));
 Widget _mi(String t,IconData i)=>ListTile(leading:Icon(i,color:cyan),title:Text(t,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)),trailing:const Icon(Icons.chevron_right),onTap:()=>go(t));
 Widget _body({Key? key}){switch(widget.page){case 'Главная':return _home(key);case 'Профиль':case 'TAJ ACCOUNT':return _account(key);case 'TAJ MARKET':return _market(key);case 'TAJ SPORT':return _sport(key);case 'TAJ COMPLAINTS':return _complaints(key);case 'TAJ SUPPORT':return _support(key);case 'TAJ FEEDBACK':return _feedback(key);case 'TAJ FAVORITES':return _favorites(key);case 'TAJ NOTIFICATIONS':return _notifications(key);case 'TAJ SETTINGS':return _settings(key);case 'TAJ ABOUT':return _simple(key,'TAJ APP','Единая цифровая экосистема.',Icons.apps);case 'Карта':return _simple(key,'TAJ MAP','Демонстрационная карта и точки интереса.',Icons.map);case 'Заказы':return _simple(key,'Мои заказы','Здесь будут поездки, доставки и покупки.',Icons.receipt_long);case 'Сообщения':return _simple(key,'TAJ CHAT','Демонстрационные диалоги.',Icons.chat);default:return _service(key,widget.page);}}
 Widget _glass(Widget child)=>ClipRRect(borderRadius:BorderRadius.circular(20),child:BackdropFilter(filter:ImageFilter.blur(sigmaX:12,sigmaY:12),child:Container(decoration:BoxDecoration(color:surface.withOpacity(.86),borderRadius:BorderRadius.circular(20),border:Border.all(color:line),boxShadow:[BoxShadow(color:Colors.black.withOpacity(widget.dark ? .10 : .035),blurRadius:16,offset:const Offset(0,6))]),child:child)));
 Widget _title(String s)=>Text(s,style:TextStyle(color:ink,fontSize:17,fontWeight:FontWeight.w900));
 Widget _home(Key? key)=>ListView(key:key,padding:const EdgeInsets.fromLTRB(18,4,18,24),children:[Text('Салом! 👋',style:TextStyle(color:muted)),Text('Чем займёмся сегодня?',style:TextStyle(color:ink,fontSize:25,fontWeight:FontWeight.w900)),const SizedBox(height:16),_glass(TextField(controller:search,style:TextStyle(color:ink),decoration:InputDecoration(prefixIcon:Icon(Icons.search,color:muted),hintText:'Поиск сервисов, товаров и мест',hintStyle:TextStyle(color:muted,fontSize:12),border:InputBorder.none),onSubmitted:(v)=>widget.onPage(v.toLowerCase().contains('спорт')?'TAJ SPORT':'TAJ MARKET'))),const SizedBox(height:16),_glass(Container(padding:const EdgeInsets.all(19),decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),gradient:const LinearGradient(colors:[Color(0xFF1459C7),Color(0xFF087EAD)])),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('TAJ APP ECOSYSTEM',style:TextStyle(color:Color(0xFFBCEBFF),fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1.3)),const SizedBox(height:8),const Text('Всё нужное —\nв одном приложении',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w900)),const SizedBox(height:12),FilledButton.tonal(onPressed:()=>widget.onPage('TAJ MARKET'),child:const Text('Открыть TAJ MARKET'))]))),const SizedBox(height:22),_title('Сервисы'),const SizedBox(height:12),GridView.count(crossAxisCount:3,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:.95,children:services.entries.map((e)=>InkWell(onTap:()=>widget.onPage(e.key),borderRadius:BorderRadius.circular(18),child:_glass(Padding(padding:const EdgeInsets.all(11),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Container(width:42,height:42,decoration:BoxDecoration(color:cyan.withOpacity(.13),borderRadius:BorderRadius.circular(14)),child:Icon(e.value,color:cyan)),Text(e.key,style:TextStyle(color:ink,fontSize:11,fontWeight:FontWeight.w800))]))))).toList()),const SizedBox(height:22),_title('Магазины TAJ MARKET'),const SizedBox(height:10),SizedBox(height:96,child:ListView(scrollDirection:Axis.horizontal,children:[_shop('TAJ TECH',Icons.devices),_shop('TAJ FASHION',Icons.checkroom),_shop('TAJ HOME STORE',Icons.chair),_shop('TAJ SPORT STORE',Icons.sports_basketball),_shop('TAJ KIDS',Icons.toys),_shop('TAJ BEAUTY STORE',Icons.spa)])),const SizedBox(height:22),_title('Быстрый доступ'),const SizedBox(height:10),Row(children:[Expanded(child:_quick('Избранное',Icons.favorite_outline,()=>widget.onPage('TAJ FAVORITES'))),const SizedBox(width:10),Expanded(child:_quick('Жалобы',Icons.report_outlined,()=>widget.onPage('TAJ COMPLAINTS')))])]);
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
