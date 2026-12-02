import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../config/theme.dart';
import 'login_screen.dart';


class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideIn;

  int _pasoActual = 0;

  // Respuestas guardadas
  final Map<String, dynamic> _respuestas = {};

  //6 preguntas de perfilamiento (sin la del nombre)
  final List<Map<String, dynamic>> _preguntas = [
    {
      'id': 'edad',
      'pregunta': '¿Cuántos años tienes?',
      'emoji': '🎂',
      'tipo': 'opciones',
      'opciones': [
        {'texto': '6 a 8 años', 'emoji': '🐣'},
        {'texto': '9 a 11 años', 'emoji': '🦊'},
        {'texto': '12 a 14 años', 'emoji': '🦁'},
        {'texto': 'Más de 15 años', 'emoji': '🦉'},
      ],
    },
    {
      'id': 'experiencia',
      'pregunta': '¿Has hecho lombricomposta antes?',
      'emoji': '🪱',
      'tipo': 'opciones',
      'opciones': [
        {'texto': '¡Nunca, es mi primera vez!', 'emoji': '🌱'},
        {'texto': 'Sí, pero poquito', 'emoji': '🌿'},
        {'texto': 'Sí, soy experto', 'emoji': '🌳'},
      ],
    },
    {
      'id': 'tiempo',
      'pregunta': '¿Cuánto tiempo tienes al día para aprender?',
      'emoji': '⏰',
      'tipo': 'opciones',
      'opciones': [
        {'texto': '5 minutos', 'emoji': '⚡'},
        {'texto': '10 minutos', 'emoji': '☕'},
        {'texto': '20 minutos o más', 'emoji': '🕐'},
      ],
    },
    {
      'id': 'motivacion',
      'pregunta': '¿Qué te emociona más de Lombriaventura?',
      'emoji': '💚',
      'tipo': 'opciones',
      'opciones': [
        {'texto': 'Aprender sobre lombrices', 'emoji': '🪱'},
        {'texto': 'Jugar y ganar monedas', 'emoji': '🎮'},
        {'texto': 'Cuidar el planeta', 'emoji': '🌍'},
        {'texto': 'Vender mi composta', 'emoji': '💰'},
      ],
    },
    {
      'id': 'tiene_lombrices',
      'pregunta': '¿Ya tienes un lombricompostero en casa?',
      'emoji': '🏠',
      'tipo': 'opciones',
      'opciones': [
        {'texto': 'Sí, ya tengo uno', 'emoji': '✅'},
        {'texto': 'No, pero quiero hacer uno', 'emoji': '🛠️'},
        {'texto': 'No, solo quiero aprender', 'emoji': '📚'},
      ],
    },
    {
      'id': 'reto',
      'pregunta': '¿Cuánto tiempo quieres mantener tu composta?',
      'emoji': '🎯',
      'tipo': 'opciones',
      'opciones': [
        {'texto': 'Unas semanas', 'emoji': '🌱'},
        {'texto': 'Unos meses', 'emoji': '🌿'},
        {'texto': '¡Para siempre!', 'emoji': '🌳'},
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _slideIn = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _siguientePaso({dynamic respuesta}) {
    final pregunta = _preguntas[_pasoActual];
    if (respuesta != null) {
      _respuestas[pregunta['id']] = respuesta;
    }

    setState(() {
      if (_pasoActual < _preguntas.length - 1) {
        _pasoActual++;
        _controller.reset();
        _controller.forward();
      } else {
        _finalizarOnboarding();
      }
    });
  }

  void _pasoAnterior() {
    if (_pasoActual > 0) {
      setState(() {
        _pasoActual--;
        _controller.reset();
        _controller.forward();
      });
    }
  }

  Future<void> _finalizarOnboarding() async {
    final configBox = await Hive.openBox('configuracion');
    
    //Guardar que ya completó el onboarding
    await configBox.put('onboarding_completado', true);
    
    // Guardar cada respuesta del perfil
    await configBox.put('perfil_edad', _respuestas['edad']);
    await configBox.put('perfil_experiencia', _respuestas['experiencia']);
    await configBox.put('perfil_tiempo', _respuestas['tiempo']);
    await configBox.put('perfil_motivacion', _respuestas['motivacion']);
    await configBox.put('perfil_tiene_lombrices', _respuestas['tiene_lombrices']);
    await configBox.put('perfil_reto', _respuestas['reto']);

    // Debug: confirmar que se guardó
    debugPrint('Onboarding completado y guardado en Hive');

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pregunta = _preguntas[_pasoActual];
    final progreso = (_pasoActual + 1) / _preguntas.length;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.verde, AppTheme.verdeClaro],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Barra de progreso
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (_pasoActual > 0)
                          IconButton(
                            icon: const Icon(Icons.arrow_back, color: Colors.white),
                            onPressed: _pasoAnterior,
                          ),
                        const Text('🪱', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 8),
                        const Text(
                          'Lombriaventura',
                          style: TextStyle(
                            fontFamily: 'Fredoka',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_pasoActual + 1}/${_preguntas.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progreso,
                        backgroundColor: Colors.white.withValues(alpha: 0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                        minHeight: 10,
                      ),
                    ),
                  ],
                ),
              ),

              // Contenido animado
              Expanded(
                child: FadeTransition(
                  opacity: _fadeIn,
                  child: SlideTransition(
                    position: _slideIn,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            pregunta['emoji'],
                            style: const TextStyle(fontSize: 80),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            pregunta['pregunta'],
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Fredoka',
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 40),
                          ...List.generate(pregunta['opciones'].length, (index) {
                            final opcion = pregunta['opciones'][index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: () => _siguientePaso(
                                  respuesta: opcion['texto'],
                                ),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 16, horizontal: 20),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.1),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        opcion['emoji'],
                                        style: const TextStyle(fontSize: 24),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Text(
                                          opcion['texto'],
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.cafe,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right,
                                          color: Colors.grey),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}