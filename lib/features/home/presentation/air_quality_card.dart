import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../weather/data/weather_models.dart';
import 'aqi_trend.dart';
const _green=Color(0xFF5B9A78),_lime=Color(0xFF8AA568),_yellow=Color(0xFFC2A659),_orange=Color(0xFFC4854F),_red=Color(0xFFBA625E),_purple=Color(0xFF85709E),_brown=Color(0xFF7A625A);
const _usColors=[_green,_yellow,_orange,_red,_purple,_brown];
const _usNames=['Good','Moderate','Unhealthy for sensitive groups','Unhealthy','Very unhealthy','Hazardous'];
const _usAdvice=['Outdoor activity is fine.','Unusually sensitive people should watch for symptoms.','Sensitive groups should limit long outdoor exertion.','Limit long outdoor exertion.','Avoid outdoor exertion.','Stay indoors in cleaner air if you can.'];
const _euColors=[_green,_lime,_yellow,_orange,_red,_purple];
const _euNames=['Good','Fair','Moderate','Poor','Very poor','Extreme'];
const _pollutants=<(String,String,List<double>?)>[('PM2.5','pm2_5',[5,15,50,90,140]),('PM10','pm10',[15,45,120,195,270]),('Ozone','ozone',[60,100,120,160,180]),('NO₂','nitrogen_dioxide',[10,25,60,100,150]),('SO₂','sulphur_dioxide',[20,40,125,190,275]),('CO','carbon_monoxide',null)];
int _band(double v,List<double> limits){final i=limits.indexWhere((x)=>v<=x);return i<0?limits.length:i;}
class AirQualityCard extends StatelessWidget{
 const AirQualityCard({super.key,required this.airQuality});final AirQuality? airQuality;
 @override Widget build(BuildContext context){
  final colors=Theme.of(context).colorScheme;final muted=TextStyle(color:colors.onSurfaceVariant,fontSize:11);
  final us=airQuality?.values['us_aqi']?.toDouble(),eu=airQuality?.values['european_aqi']?.toDouble();
  final ub=us==null?null:_band(us,const [50,100,150,200,300]),eb=eu==null?null:_band(eu,const [20,40,60,80,100]);
  return Material(color:Colors.transparent,elevation:1,shadowColor:colors.primary.withValues(alpha:0.14),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(28),side:BorderSide(color:colors.primary.withValues(alpha:0.15),width:0.8)),clipBehavior:Clip.antiAlias,child:Ink(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color.alphaBlend(colors.primary.withValues(alpha:0.10),colors.surfaceContainerHigh),Color.alphaBlend(colors.secondary.withValues(alpha:0.08),colors.surfaceContainerHigh)])),child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text('Air quality',style:muted.copyWith(fontSize:14)),const SizedBox(height:12),
   Row(children:[Text(us?.round().toString()??'—',style:TextStyle(color:colors.onSurface,fontSize:52,height:1,letterSpacing:-2)),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_Status(text:ub==null?'Unavailable':_usNames[ub],color:ub==null?colors.outlineVariant:_usColors[ub],size:15),const SizedBox(height:3),Text('US AQI',style:muted)]))]),
   const SizedBox(height:14),SizedBox(height:12,child:Stack(alignment:Alignment.center,children:[Row(children:[for(var i=0;i<6;i++)Expanded(flex:i==4?2:1,child:Container(height:4,margin:const EdgeInsets.symmetric(horizontal:1),color:_usColors[i]))]),if(us!=null)Align(alignment:Alignment((us/350).clamp(0.0,1.0)*2-1,0),child:Container(width:12,height:12,decoration:BoxDecoration(color:colors.onSurface,shape:BoxShape.circle,border:Border.all(color:colors.surfaceContainerHigh,width:2))))])),
   if(ub!=null)...[const SizedBox(height:10),Text(_usAdvice[ub],style:muted.copyWith(fontSize:12))],
   if(airQuality!=null)AqiTrend(airQuality:airQuality!),
   const SizedBox(height:18),LayoutBuilder(builder:(context,box)=>Wrap(spacing:8,runSpacing:8,children:[for(final p in _pollutants)SizedBox(width:(box.maxWidth-8)/2,child:_Tile(label:p.$1,value:airQuality?.values[p.$2]?.toDouble(),limits:p.$3))])),
   const SizedBox(height:14),Row(children:[Text('European AQI ',style:muted),Expanded(child:_Status(text:eb==null?'—':'${eu!.round()} · ${_euNames[eb]}',color:eb==null?colors.outlineVariant:_euColors[eb],size:11)),if(airQuality!=null)Text(DateFormat('h:mm a').format(airQuality!.time),style:muted)]),
   const SizedBox(height:8),Text('Model estimates. Pollutant colours use European index bands.',style:muted.copyWith(fontSize:10)),
  ]))));
 }
}
class _Status extends StatelessWidget{
 const _Status({required this.text,required this.color,required this.size});final String text;final Color color;final double size;
 @override Widget build(BuildContext context)=>Row(children:[Container(width:8,height:8,decoration:BoxDecoration(color:color,shape:BoxShape.circle)),const SizedBox(width:6),Flexible(child:Text(text,style:TextStyle(color:Theme.of(context).colorScheme.onSurface,fontSize:size)))]);
}
class _Tile extends StatelessWidget{
 const _Tile({required this.label,required this.value,required this.limits});final String label;final double? value;final List<double>? limits;
 @override Widget build(BuildContext context){
  final colors=Theme.of(context).colorScheme;final muted=TextStyle(color:colors.onSurfaceVariant,fontSize:10);final band=value==null||limits==null?null:_band(value!,limits!);final tint=band==null?colors.outlineVariant:_euColors[band];
  return Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Color.alphaBlend(tint.withValues(alpha:0.16),colors.surfaceContainerHigh),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(label,style:muted.copyWith(fontSize:11)),const SizedBox(height:4),
   FittedBox(fit:BoxFit.scaleDown,child:Row(crossAxisAlignment:CrossAxisAlignment.baseline,textBaseline:TextBaseline.alphabetic,children:[Text(value?.toStringAsFixed(1)??'—',style:TextStyle(color:colors.onSurface,fontSize:20)),Text(' µg/m³',style:muted)])),
   const SizedBox(height:8),Row(children:[for(var i=0;i<6;i++)Expanded(child:Container(height:3,margin:const EdgeInsets.only(right:2),color:band!=null&&i<=band?tint:colors.outlineVariant))]),
   const SizedBox(height:6),Text(limits==null?'Not rated':band==null?'No data':_euNames[band],style:muted),
  ]));
 }
}
