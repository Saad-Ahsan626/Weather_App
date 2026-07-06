import 'package:flutter/material.dart';
import 'package:weather_app/presentation/widgets/city_data_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
            ),
          ),
          const Positioned(
            top: 100,
            left: 0,
            right: 0,
            child: CityDataCard(
              cityName: 'Montreal',
              temperature: '19',
              weatherCondition: 'Mostly Clear',
              highTemp: '24',
              lowTemp: '18',
            ),
          ),
        ],
      ),
    );
  }
}
