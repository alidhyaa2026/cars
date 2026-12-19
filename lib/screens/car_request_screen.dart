import 'package:flutter/material.dart';

import '../data/iraq_catalog.dart';
import '../services/car_service.dart';

class CarRequestScreen extends StatefulWidget {
  const CarRequestScreen({super.key, required this.onSignIn});
  final VoidCallback onSignIn;
  @override
  State<CarRequestScreen> createState() => _CarRequestScreenState();
}

class _CarRequestScreenState extends State<CarRequestScreen> {
  final _brand=TextEditingController();
  final _model=TextEditingController();
  final _budget=TextEditingController();
  final _details=TextEditingController();
  String _governorate=IraqCatalog.governorates.first;
  String _currency='USD';
  bool _busy=false;
  String? _error;
  @override
  void dispose(){_brand.dispose();_model.dispose();_budget.dispose();_details.dispose();super.dispose();}

  Future<void> _submit() async {
    if(CarService.currentUser==null){widget.onSignIn();return;}
    if(_brand.text.trim().isEmpty){setState(()=>_error='اكتب الشركة أو النوع الذي تبحث عنه.');return;}
    setState(()=>_busy=true);
    try{
      await CarService.requestCar(userId:CarService.currentUser!.id,brand:_brand.text,model:_model.text,yearFrom:null,yearTo:null,budget:num.tryParse(_budget.text.replaceAll(',','')),currency:_currency,governorate:_governorate,details:_details.text);
      if(!mounted)return;
      await showDialog<void>(context:context,builder:(context)=>AlertDialog(icon:const Icon(Icons.mark_email_read_outlined,color:Color(0xFF11845D),size:42),title:const Text('وصل طلبك للمعارض'),content:const Text('راح نطابق طلبك مع الإعلانات المتوفرة بالمنطقة. تابع إشعاراتك داخل التطبيق.'),actions:[FilledButton(onPressed:()=>Navigator.pop(context),child:const Text('تمام'))]));
      if(mounted)Navigator.pop(context);
    }catch(e){if(mounted)setState(()=>_error='تعذر إرسال الطلب. ${e.toString()}');}
    finally{if(mounted)setState(()=>_busy=false);}
  }

  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('ابحث لي عن سيارة')),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:600),child:ListView(padding:const EdgeInsets.all(18),children:[
    Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:const Color(0xFF102B55),borderRadius:BorderRadius.circular(18)),child:const Text('اكتب المواصفات والميزانية، ونوصل طلبك للمعارض القريبة.',style:TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w800,height:1.5))),
    const SizedBox(height:18),
    TextField(controller:_brand,decoration:const InputDecoration(labelText:'الشركة أو النوع',prefixIcon:Icon(Icons.directions_car_outlined))),
    const SizedBox(height:11),TextField(controller:_model,decoration:const InputDecoration(labelText:'الموديل (اختياري)')),
    const SizedBox(height:11),
    Row(children:[Expanded(child:TextField(controller:_budget,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'أعلى ميزانية (اختياري)'))),const SizedBox(width:9),Expanded(child:DropdownButtonFormField<String>(value:_currency,decoration:const InputDecoration(labelText:'العملة'),items:const[DropdownMenuItem(value:'USD',child:Text('دولار')),DropdownMenuItem(value:'IQD',child:Text('دينار'))],onChanged:(v)=>setState(()=>_currency=v??'USD')))]),
    const SizedBox(height:11),DropdownButtonFormField<String>(value:_governorate,decoration:const InputDecoration(labelText:'المحافظة'),items:IraqCatalog.governorates.map((g)=>DropdownMenuItem(value:g,child:Text(g))).toList(),onChanged:(v)=>setState(()=>_governorate=v??_governorate)),
    const SizedBox(height:11),TextField(controller:_details,maxLines:4,maxLength:500,decoration:const InputDecoration(labelText:'تفاصيل إضافية (اختياري)',alignLabelWithHint:true)),
    if(_error!=null)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(_error!,style:const TextStyle(color:Colors.red))),
    const SizedBox(height:12),FilledButton.icon(onPressed:_busy?null:_submit,icon:_busy?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.send_rounded),label:Text(_busy?'جاري الإرسال':'أرسل طلبي'),style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(50),backgroundColor:const Color(0xFF11845D),foregroundColor:Colors.white)),
  ]))));
}
