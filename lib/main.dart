import 'package:flutter/material.dart';
import 'dart:async';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Добавили импорт

void main() {
  runApp(const MaterialApp(home: StepCounterApp()));
}

class StepCounterApp extends StatefulWidget {
  const StepCounterApp({Key? key}) : super(key: key);

  @override
  _StepCounterAppState createState() => _StepCounterAppState();
}

class _StepCounterAppState extends State<StepCounterApp> {
  late Stream<StepCount> _stepCountStream;
  late Stream<PedestrianStatus> _pedestrianStatusStream;
  
  String _status = '?';
  String _steps = '0';
  int? _initialSteps; 

  @override
  void initState() {
    super.initState();
    _loadSavedSteps(); // Загружаем данные из кэша при старте
    initPlatformState();
  }

  // МЕТОД: Загрузка данных из кэша
  Future<void> _loadSavedSteps() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _initialSteps = prefs.getInt('initialSteps');
    });
  }

  // МЕТОД: Сохранение данных в кэш
  Future<void> _saveInitialSteps(int steps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('initialSteps', steps);
  }

  // МЕТОД: Сброс (если захотите начать с нуля)
  Future<void> _resetSteps() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('initialSteps');
    setState(() {
      _initialSteps = null;
      _steps = "0";
    });
  }

  Future<void> initPlatformState() async {
    if (await Permission.activityRecognition.request().isGranted) {
      _pedestrianStatusStream = Pedometer.pedestrianStatusStream;
      _stepCountStream = Pedometer.stepCountStream;

      _stepCountStream.listen(onStepCount).onError(onStepCountError);
      _pedestrianStatusStream.listen(onPedestrianStatusChanged).onError(onPedestrianStatusError);
    } else {
      setState(() { _steps = "Нет доступа"; });
    }
  }

  void onStepCount(StepCount event) {
    // Если в кэше ничего не было, сохраняем текущее значение как начальное
    if (_initialSteps == null) {
      _initialSteps = event.steps;
      _saveInitialSteps(event.steps);
    }

    setState(() {
      _steps = (event.steps - _initialSteps!).toString();
    });
  }

  void onPedestrianStatusChanged(PedestrianStatus event) {
    setState(() { _status = event.status; });
  }

  void onStepCountError(error) {
    setState(() { _steps = 'Ошибка: $error'; });
  }

  void onPedestrianStatusError(error) {
    setState(() { _status = 'Статус недоступен'; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Шагомер с кэшем'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetSteps, // Кнопка сброса
            tooltip: 'Сбросить счетчик',
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text('Шаги за сессию:', style: TextStyle(fontSize: 24)),
            Text(_steps, style: const TextStyle(fontSize: 80, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Icon(
              _status == 'walking' ? Icons.directions_walk : Icons.accessibility_new,
              size: 60,
              color: _status == 'walking' ? Colors.green : Colors.blueGrey,
            ),
            Text('Статус: $_status'),
          ],
        ),
      ),
    );
  }
}