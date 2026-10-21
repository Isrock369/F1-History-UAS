import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/formatters.dart';
import '../models/openf1_models.dart';
import '../services/openf1_service.dart';
import '../widgets/f1_widgets.dart';
import 'session_result_screen.dart';

class GrandPrixDetailScreen extends StatefulWidget {
  final Meeting meeting; final int round,total;
  const GrandPrixDetailScreen({super.key,required this.meeting,required this.round,required this.total});
  @override State<GrandPrixDetailScreen> createState()=>_GrandPrixDetailScreenState();
}
class _GrandPrixDetailScreenState extends State<GrandPrixDetailScreen> {
  late Future<List<Session>> future; @override void initState(){super.initState();future=openF1.sessions(widget.meeting.meetingKey);}
  @override Widget build(BuildContext context)=>Scaffold(bottomNavigationBar:const AppBottomNav(active:1,nested:true),body:SafeArea(child:Column(children:[
    const ScreenBackHeader('Detail Grand Prix'),
    Expanded(child:FutureBuilder<List<Session>>(future:future,builder:(context,s){
      if(s.connectionState!=ConnectionState.done)return const LoadingState('Memuat sesi...');
      if(s.hasError)return ErrorState(error:s.error,onRetry:()=>setState(()=>future=openF1.sessions(widget.meeting.meetingKey)));
      final sessions=s.data??[]; final race=sessions.where((x)=>x.type.toLowerCase()=='race'||x.name.toLowerCase()=='race').toList();
      return ListView(padding:const EdgeInsets.fromLTRB(20,8,20,20),children:[
        EventContextCard(meeting:widget.meeting,round:widget.round,total:widget.total),const SizedBox(height:12),
        _CircuitOverview(meeting:widget.meeting,sessionCount:sessions.length),const SizedBox(height:18),
        SectionHeading(title:'Sesi akhir pekan',action:'${sessions.where((x)=>x.dateEnd.isBefore(DateTime.now())).length} / ${sessions.length} selesai'),const SizedBox(height:6),Text('Pilih sesi untuk melihat hasil dan klasifikasi.',style:AppText.caption()),const SizedBox(height:10),
        ...sessions.map((x)=>Padding(padding:const EdgeInsets.only(bottom:6),child:_SessionRow(session:x,onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>SessionResultScreen(meeting:widget.meeting,session:x,round:widget.round,total:widget.total)))))),
        if(race.isNotEmpty)...[const SizedBox(height:10),PrimaryButton(text:'Lihat hasil Race  ↗',height:44,onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>SessionResultScreen(meeting:widget.meeting,session:race.last,round:widget.round,total:widget.total))))],
      ]);
    }))
  ])));
}

class _CircuitOverview extends StatelessWidget {
  final Meeting meeting; final int sessionCount; const _CircuitOverview({required this.meeting,required this.sessionCount});
  @override Widget build(BuildContext context)=>Container(decoration:f1Card(),clipBehavior:Clip.antiAlias,child:Column(children:[
    SizedBox(height:170,child:Stack(fit:StackFit.expand,children:[Container(color:AppColors.surface2),if(meeting.circuitImage.isNotEmpty)Image.network(meeting.circuitImage,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const SizedBox()),const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x220B0B0F),Color(0xF00B0B0F)]))),Positioned(left:16,top:14,child:Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),decoration:BoxDecoration(color:AppColors.red,borderRadius:BorderRadius.circular(4)),child:Text('SELESAI',style:AppText.overline(AppColors.text)))),Positioned(left:16,bottom:14,right:16,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(meeting.circuitShortName.toUpperCase(),style:AppText.titleLarge()),Text('${meeting.location} · ${meeting.countryName}',style:AppText.caption())]))])),
    Padding(padding:const EdgeInsets.all(16),child:Row(children:[_Telemetry('${meeting.year}','MUSIM'),_Telemetry('$sessionCount','SESI'),_Telemetry(meeting.circuitType.toUpperCase().contains('STREET')?'STREET':'PERMANEN','TIPE')]))
  ]));
}
class _Telemetry extends StatelessWidget { final String value,label; const _Telemetry(this.value,this.label); @override Widget build(BuildContext context)=>Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:AppText.mono(value.length>7?15:22)),const SizedBox(height:4),Text(label,style:AppText.overline(AppColors.muted))])); }
class _SessionRow extends StatelessWidget { final Session session; final VoidCallback onTap; const _SessionRow({required this.session,required this.onTap}); @override Widget build(BuildContext context)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(16),child:Container(padding:const EdgeInsets.symmetric(horizontal:16,vertical:14),decoration:f1Card(),child:Row(children:[Container(width:40,height:40,decoration:BoxDecoration(color:AppColors.red.withOpacity(.10),borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.schedule,color:AppColors.red,size:20)),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(session.name,style:AppText.label()),const SizedBox(height:2),Text(sessionTime(session.dateStart),style:AppText.caption())])),Icon(session.dateEnd.isBefore(DateTime.now())?Icons.chevron_right_rounded:Icons.lock_clock_rounded,color:AppColors.muted,size:20)])));
}
