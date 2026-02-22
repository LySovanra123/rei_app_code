import 'package:flutter/material.dart';
import 'Auth/addInformation_page.dart';
import 'Auth/login_page.dart';
import 'Auth/register_page.dart';
import 'UIMain/MainPage.dart';
import 'appConfig.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  runApp(
      const MyApp()
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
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