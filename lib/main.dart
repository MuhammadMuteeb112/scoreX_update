import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'home/home_bloc.dart';
import 'home/home_page.dart';
import 'services/sports_api_repository.dart';

void main() {
  runApp(const ScoreXApp());
}

class ScoreXApp extends StatelessWidget {
  const ScoreXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      create: (_) => SportsApiRepository(),
      dispose: (repository) => repository.close(),
      child: BlocProvider(
        create: (context) =>
            HomeBloc(repository: context.read<SportsApiRepository>())
              ..add(const HomeStarted()),
        child: MaterialApp(
          title: 'ScoreX',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF078B43),
              primary: const Color(0xFF078B43),
              surface: const Color(0xFFFFFEFB),
            ),
            scaffoldBackgroundColor: const Color(0xFFFFFEFB),
            useMaterial3: true,
            fontFamily: 'Roboto',
          ),
          home: const HomePage(),
        ),
      ),
    );
  }
}
