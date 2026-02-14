import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:learn9/auth/addInformation_page.dart';
import 'package:learn9/auth/login_page.dart';
import 'package:learn9/auth/register_page.dart';
import 'package:learn9/pageMain/Home.dart';
import 'package:learn9/pageMain/MainPage.dart';

import 'appConfig.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  runApp(

    // DevicePreview(
    //   enabled: true,
    //   builder: (context) => const MyApp(),
    // )
    const MyApp()
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // useInheritedMediaQuery: true,
      // locale: DevicePreview.locale(context),
      // builder: DevicePreview.appBuilder,
      // home: MainPage(),

      initialRoute: '/register',
      routes: {
        '/login':(context) =>  LoginPage(),
        '/register':(context) =>  RegisterPage(),
        '/addInformation':(context) => AddInformationPage(),
        '/home': (context)=>MainPage(),
      },

    );
  }
}