import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF131313),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const PepeApp());
}

class PepeApp extends StatelessWidget {
  const PepeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pepe Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFF43A047),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF43A047),
          secondary: Color(0xFF1A1A1B),
          tertiary: Color(0xFF00E676),
          surface: Color(0xFF131313),
          onSurface: Color(0xFFE5E2E1),
          error: Color(0xFFFFB4AB),
        ),
      ),
      home: const PepeHomeScreen(),
    );
  }
}

enum AssistantState {
  initializing,
  idle,
  listening,
  processing,
  speaking,
  permissionDenied,
}

class LogEntry {
  final String text;
  final bool isUser;
  final String timestamp;

  LogEntry({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class PepeHomeScreen extends StatefulWidget {
  const PepeHomeScreen({super.key});

  @override
  State<PepeHomeScreen> createState() => _PepeHomeScreenState();
}

class _PepeHomeScreenState extends State<PepeHomeScreen> with SingleTickerProviderStateMixin {
  // Speech & TTS Engines
  late stt.SpeechToText _speech;
  late FlutterTts _tts;
  
  // App States
  AssistantState _state = AssistantState.initializing;
  String _currentStatusText = 'INITIALIZING SYSTEM...';
  String _recognizedText = '';
  final List<LogEntry> _history = [];
  
  // UI & Controller
  final TextEditingController _commandController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();
  late AnimationController _glowController;

  // Custom configuration options
  bool _isAlwaysListening = true;
  Timer? _continuousListeningTimer;
  Timer? _restartTimer;

  // Jokes Database
  final List<String> _jokes = [
    "Why do frogs write bugs? Because they like to ribbit-test!",
    "Why did the frog programmer quit? He didn't get enough green-threads!",
    "How many programmers does it take to change a light bulb? None, that's a hardware problem!",
    "What is a programmer's favorite place to hang out? The Space Bar!",
    "Why do Java developers wear glasses? Because they can't C sharp!",
  ];

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _tts = FlutterTts();
    
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _initAssistant();
  }

  @override
  void dispose() {
    _continuousListeningTimer?.cancel();
    _restartTimer?.cancel();
    _glowController.dispose();
    _commandController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  // Initialize Speech and TTS Services
  Future<void> _initAssistant() async {
    setState(() {
      _state = AssistantState.initializing;
      _currentStatusText = 'ACQUIRING PERMISSIONS...';
    });

    // Request permissions
    final micStatus = await Permission.microphone.request();
    final speechStatus = await Permission.speech.request();

    if (micStatus.isGranted && speechStatus.isGranted) {
      _addLog("SYSTEM: Audio channels and neural links established.", isUser: false);
      
      setState(() {
        _currentStatusText = 'INITIALIZING SPEECH ENGINE...';
      });

      try {
        bool speechAvailable = await _speech.initialize(
          onStatus: _onSpeechStatus,
          onError: _onSpeechError,
        );

        // Configure TTS
        await _tts.setLanguage("en-US");
        await _tts.setPitch(1.0);
        await _tts.setSpeechRate(0.5); // Slightly slower for an engineered/robotic feel
        
        _tts.setStartHandler(() {
          if (mounted) {
            setState(() {
              _state = AssistantState.speaking;
              _currentStatusText = 'PEPE IS SPEAKING...';
            });
          }
        });

        _tts.setCompletionHandler(() {
          if (mounted) {
            setState(() {
              _state = AssistantState.idle;
              _currentStatusText = 'PEPE STANDING BY...';
            });
            if (_isAlwaysListening) {
              _scheduleListeningRestart(const Duration(milliseconds: 600));
            }
          }
        });

        _tts.setErrorHandler((msg) {
          _addLog("TTS ERROR: $msg", isUser: false);
          if (mounted) {
            setState(() {
              _state = AssistantState.idle;
              _currentStatusText = 'PEPE STANDING BY...';
            });
            if (_isAlwaysListening) {
              _scheduleListeningRestart(const Duration(milliseconds: 1000));
            }
          }
        });

        if (speechAvailable) {
          setState(() {
            _state = AssistantState.idle;
            _currentStatusText = 'PEPE STANDING BY...';
          });
          _addLog("PEPE: Sentient Amphibian Interface online. Say 'Hey Pepe' to wake me.", isUser: false);
          _speak("Sentient Amphibian Interface online. Ready for command, boss.");
          // Note: Speech listening will automatically start via setCompletionHandler when _speak finishes speaking.
        } else {
          _addLog("SYSTEM ERROR: Speech recognition unavailable on this device.", isUser: false);
          setState(() {
            _state = AssistantState.permissionDenied;
            _currentStatusText = 'SPEECH ENGINE ERROR';
          });
        }
      } catch (e) {
        _addLog("SYSTEM EXCEPTION: $e", isUser: false);
        setState(() {
          _state = AssistantState.permissionDenied;
          _currentStatusText = 'CRITICAL INIT ERROR';
        });
      }
    } else {
      _addLog("SYSTEM ERROR: Microphone permissions denied.", isUser: false);
      setState(() {
        _state = AssistantState.permissionDenied;
        _currentStatusText = 'ACCESS DENIED';
      });
    }
  }

  // Unified listening restart mechanism with debounce/back-off throttle
  void _scheduleListeningRestart(Duration delay) {
    _restartTimer?.cancel();
    _restartTimer = Timer(delay, () {
      if (mounted && _isAlwaysListening && _state == AssistantState.idle && !_speech.isListening) {
        _startListening();
      }
    });
  }

  // Handle Speech Recognition Status changes
  void _onSpeechStatus(String status) {
    if (!mounted) return;
    debugPrint("Speech status: $status");
    
    if (status == 'listening') {
      setState(() {
        _state = AssistantState.listening;
        _currentStatusText = 'LISTENING FOR "HEY PEPE"...';
      });
    } else if (status == 'notListening' || status == 'done') {
      // If we stopped listening and we aren't currently speaking or processing, restart listening
      if (_state == AssistantState.listening) {
        setState(() {
          _state = AssistantState.idle;
          _currentStatusText = 'PEPE STANDING BY...';
        });
      }
      
      // Auto-restart listening if always listening is on and we are idle
      if (_isAlwaysListening && _state == AssistantState.idle) {
        _scheduleListeningRestart(const Duration(milliseconds: 800));
      }
    }
  }

  // Handle Speech Recognition Errors
  void _onSpeechError(dynamic errorNotification) {
    if (!mounted) return;
    debugPrint("Speech error: ${errorNotification.errorMsg}");
    
    // Auto restart listening after errors if we are in always-listening mode.
    // Use an explicit 2.5-second back-off to let the hardware/Google engine release.
    if (_isAlwaysListening && _state != AssistantState.speaking && _state != AssistantState.processing) {
      _scheduleListeningRestart(const Duration(milliseconds: 2500));
    }
  }

  // Start Speech Recognition
  Future<void> _startListening() async {
    if (_state == AssistantState.speaking || _state == AssistantState.processing) return;
    if (_speech.isListening) return; // Critical guard: prevent concurrent active listeners
    
    try {
      await _speech.listen(
        onResult: (result) {
          if (mounted) {
            setState(() {
              _recognizedText = result.recognizedWords;
            });
            _processSpeechInput(result.recognizedWords, result.finalResult);
          }
        },
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: false,
        listenMode: stt.ListenMode.dictation,
      );
    } catch (e) {
      debugPrint("Error starting speech: $e");
    }
  }

  // Stop Speech Recognition
  Future<void> _stopListening() async {
    _restartTimer?.cancel(); // Cancel any scheduled restarts when stop is explicitly requested
    await _speech.stop();
  }

  // Process live speech inputs
  void _processSpeechInput(String text, bool isFinal) {
    if (text.trim().isEmpty) return;

    final lowerText = text.toLowerCase();
    
    // Look for wake phrase "hey pepe" or "pepe"
    if (lowerText.contains("hey pepe") || lowerText.contains("pepe")) {
      // Only process on final result to avoid processing partial matches
      if (isFinal) {
        // Extract the command part (everything after "hey pepe" or "pepe")
        String commandText = text;
        
        if (lowerText.contains("hey pepe")) {
          // Remove "hey pepe" and get what comes after
          final pepeIndex = lowerText.indexOf("hey pepe");
          commandText = text.substring(pepeIndex + "hey pepe".length).trim();
        } else if (lowerText.contains("pepe")) {
          // Remove just "pepe" and get what comes after
          final pepeIndex = lowerText.indexOf("pepe");
          commandText = text.substring(pepeIndex + "pepe".length).trim();
        }
        
        // If there's no command after the wake word, log just the wake activation
        if (commandText.isEmpty) {
          _addLog(text, isUser: true);
          _executeCommand("wake");
        } else {
          // Log the full input but execute only the command part
          _addLog(text, isUser: true);
          _executeCommand(commandText);
        }
        
        setState(() {
          _recognizedText = '';
        });
      }
    }
  }

  // Execute Command
  Future<void> _executeCommand(String commandText) async {
    setState(() {
      _state = AssistantState.processing;
      _currentStatusText = 'PROCESSING QUERY...';
    });

    final query = commandText.toLowerCase();
    String response = '';

    // Greeting matching
    if (query.contains("hello") || query.contains("hi") || query.contains("wake up") || query.contains("hey pepe") || query == "wake") {
      // If it only contained the wake word
      if (query.trim() == "hey pepe" || query.trim() == "pepe" || query.trim() == "wake") {
        response = "Ribbit. Yes boss, I am listening. What can I do for you?";
      } else {
        response = "Ribbit! Greetings human. Pepe interface is active and listening.";
      }
    } 
    // Time matching
    else if (query.contains("time")) {
      final String timeStr = DateFormat('hh:mm a').format(DateTime.now());
      response = "The current system time is $timeStr.";
    } 
    // Date matching
    else if (query.contains("date") || query.contains("day")) {
      final String dateStr = DateFormat('EEEE, MMMM d, y').format(DateTime.now());
      response = "Today's calendar date is $dateStr.";
    } 
    // Joke matching
    else if (query.contains("joke")) {
      final randomJoke = (_jokes..shuffle()).first;
      response = randomJoke;
    } 
    // Creator / Self Info matching
    else if (query.contains("who are you") || query.contains("your name") || query.contains("what are you")) {
      response = "I am Pepe, the Sentient Amphibian Interface, engineered to serve your request parameters.";
    } 
    // Help / Command List matching
    else if (query.contains("help") || query.contains("command")) {
      response = "I respond to: Greeting, Time, Date, Jokes, or Identity queries. Say 'Hey Pepe' followed by your request.";
    }
    // Default fallback
    else {
      response = "Ribbit. Command not recognized. Parsing algorithm returned status code 404.";
    }

    // Delay slightly to simulate computing/neural activity
    await Future.delayed(const Duration(milliseconds: 800));

    _addLog("PEPE: $response", isUser: false);
    _speak(response);
  }

  // Speak response out loud using Flutter TTS
  Future<void> _speak(String text) async {
    await _stopListening(); // Stop recognition to prevent feeding back speaker output
    await _tts.speak(text);
  }

  // Add items to command list log
  void _addLog(String text, {required bool isUser}) {
    final timestamp = DateFormat('HH:mm:ss').format(DateTime.now());
    setState(() {
      _history.add(LogEntry(
        text: text,
        isUser: isUser,
        timestamp: timestamp,
      ));
    });
    
    // Auto-scroll to the bottom of the terminal log
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // Handlers for terminal manual typing
  void _handleManualCommand() {
    final text = _commandController.text.trim();
    if (text.isEmpty) return;

    _commandController.clear();
    _addLog(text, isUser: true);
    _executeCommand(text);
    _inputFocusNode.requestFocus();
  }

  // Toggle Continuous Listening
  void _toggleAlwaysListening() {
    setState(() {
      _isAlwaysListening = !_isAlwaysListening;
    });

    if (_isAlwaysListening) {
      _addLog("SYSTEM: Background continuous listener enabled.", isUser: false);
      _startListening();
    } else {
      _addLog("SYSTEM: Continuous listening suspended. Manual trigger required.", isUser: false);
      _stopListening();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Styling constants from DESIGN.md
    const Color surfaceBg = Color(0xFF121212);
    const Color cardBg = Color(0xFF1A1A1B);
    const Color primaryGreen = Color(0xFF43A047);
    const Color activeBorderColor = Color(0xFF43A047);
    const Color inactiveBorderColor = Color(0xFF2E2E30);

    // Glowing animation value
    final glowVal = _glowController.value;

    return Scaffold(
      backgroundColor: surfaceBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header HUD Card
              _buildHeaderHUD(cardBg, inactiveBorderColor, primaryGreen),

              const SizedBox(height: 16),

              // Main Dashboard Area (Contains Pepe Visualizer + Log Console)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth > 600) {
                      // Desktop/Tablet horizontal split
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 4,
                            child: _buildVisualizerCard(
                              cardBg, 
                              _state == AssistantState.listening ? activeBorderColor : inactiveBorderColor, 
                              primaryGreen, 
                              glowVal,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 6,
                            child: _buildConsoleCard(cardBg, inactiveBorderColor, primaryGreen),
                          ),
                        ],
                      );
                    } else {
                      // Mobile vertical stacked layout
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 4,
                            child: _buildVisualizerCard(
                              cardBg, 
                              _state == AssistantState.listening || _state == AssistantState.speaking
                                ? activeBorderColor 
                                : inactiveBorderColor, 
                              primaryGreen, 
                              glowVal,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            flex: 5,
                            child: _buildConsoleCard(cardBg, inactiveBorderColor, primaryGreen),
                          ),
                        ],
                      );
                    }
                  },
                ),
              ),

              const SizedBox(height: 16),

              // Bottom Terminal Input Field
              _buildTerminalInput(cardBg, primaryGreen),
            ],
          ),
        ),
      ),
    );
  }

  // HEADER HUD
  Widget _buildHeaderHUD(Color cardBg, Color borderColor, Color primaryGreen) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      padding: const EdgeInsets.all(12),
      child: Stack(
        children: [
          // Corner Dots Grid (The Pepe Brand Signature)
          const Positioned(
            right: 0,
            top: 0,
            child: PepeAccentGrid(),
          ),
          
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SENTIENT AMPHIBIAN INTERFACE v1.0.0',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _state == AssistantState.permissionDenied
                          ? Colors.red
                          : (_state == AssistantState.listening || _state == AssistantState.speaking
                              ? const Color(0xFF00E676)
                              : Colors.amber),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'SYSTEM: ${_state.name.toUpperCase()} | STATUS: $_currentStatusText',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        color: const Color(0xFFC8C6C7),
                        letterSpacing: 1.0,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // CENTRAL PEPE VISUALIZER CARD
  Widget _buildVisualizerCard(Color cardBg, Color borderColor, Color primaryGreen, double glowVal) {
    bool isActive = _state == AssistantState.listening || _state == AssistantState.speaking;
    
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: borderColor, 
          width: 1,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: primaryGreen.withOpacity(0.15),
                  blurRadius: 15 * glowVal,
                  spreadRadius: 2,
                )
              ]
            : null,
      ),
      padding: const EdgeInsets.all(16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Corner Dots
          const Positioned(
            left: 0,
            top: 0,
            child: PepeAccentGrid(),
          ),

          // Central Graphic
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Pulsing green container for the Avatar
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive ? primaryGreen : const Color(0xFF2E2E30),
                    width: 2,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: primaryGreen.withOpacity(0.25),
                            blurRadius: 20 * glowVal,
                            spreadRadius: 4,
                          )
                        ]
                      : null,
                ),
                child: CircleAvatar(
                  radius: 70,
                  backgroundColor: const Color(0xFF131313),
                  backgroundImage: const AssetImage('assets/pepe.png'),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.transparent,
                          const Color(0xFF121212).withOpacity(isActive ? 0.0 : 0.6),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Spoken waveform simulation / Wavebar
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 4,
                width: isActive ? 180 : 40,
                decoration: BoxDecoration(
                  color: isActive ? primaryGreen : const Color(0xFF2E2E30),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              
              // Real-time transcribed text display
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  _state == AssistantState.listening
                      ? (_recognizedText.isEmpty ? "Say: \"Hey Pepe, ...\"" : "\"$_recognizedText\"")
                      : (_state == AssistantState.speaking ? "Speaking..." : "PEPE STANDING BY"),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isActive ? Colors.white : const Color(0xFF899484),
                    fontStyle: _state == AssistantState.listening ? FontStyle.italic : FontStyle.normal,
                    fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Listener Config Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _state == AssistantState.initializing ? null : _toggleAlwaysListening,
                    icon: Icon(
                      _isAlwaysListening ? Icons.mic : Icons.mic_off,
                      size: 14,
                      color: _isAlwaysListening ? primaryGreen : Colors.grey,
                    ),
                    label: Text(
                      _isAlwaysListening ? 'ALWAYS LISTENING ON' : 'MANUAL MODE',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 9,
                        letterSpacing: 1,
                        color: _isAlwaysListening ? primaryGreen : Colors.grey,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: _isAlwaysListening ? primaryGreen : const Color(0xFF2E2E30),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                  ),
                  if (!_isAlwaysListening) ...[
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _state == AssistantState.listening ? _stopListening : _startListening,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: Text(
                        _state == AssistantState.listening ? 'STOP' : 'TAP TO TALK',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ],
              )
            ],
          ),
        ],
      ),
    );
  }

  // TERMINAL LOG / CONSOLE CARD
  Widget _buildConsoleCard(Color cardBg, Color borderColor, Color primaryGreen) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header of console card
          Container(
            padding: const EdgeInsets.only(bottom: 8),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFF2E2E30), width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TERMINAL MONITOR',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  'OUTPUT: READY',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    color: primaryGreen,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Terminal Log list
          Expanded(
            child: Theme(
              data: Theme.of(context).copyWith(
                scrollbarTheme: ScrollbarThemeData(
                  thickness: WidgetStateProperty.all(4),
                  thumbColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.hovered)) {
                      return primaryGreen;
                    }
                    return const Color(0xFF353534);
                  }),
                  radius: const Radius.circular(2),
                ),
              ),
              child: Scrollbar(
                controller: _scrollController,
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: _history.length,
                  padding: const EdgeInsets.only(right: 8),
                  itemBuilder: (context, index) {
                    final log = _history[index];
                    final isUser = log.isUser;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '[${log.timestamp}] ',
                                style: GoogleFonts.jetBrainsMono(
                                  color: const Color(0xFF474647),
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                isUser ? 'USER> ' : 'PEPE> ',
                                style: GoogleFonts.jetBrainsMono(
                                  color: isUser ? const Color(0xFF00E676) : primaryGreen,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  log.text,
                                  style: GoogleFonts.jetBrainsMono(
                                    color: isUser ? const Color(0xFFE5E2E3) : const Color(0xFFBFCAB9),
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // BOTTOM INPUT TERMINAL (TEXT CONTROL FALLBACK)
  Widget _buildTerminalInput(Color cardBg, Color primaryGreen) {
    bool isProcessing = _state == AssistantState.processing;
    
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: _inputFocusNode.hasFocus ? primaryGreen : const Color(0xFF2E2E30),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Text(
                  'COMMAND >',
                  style: GoogleFonts.jetBrainsMono(
                    color: primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _commandController,
                  focusNode: _inputFocusNode,
                  onSubmitted: (_) => _handleManualCommand(),
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12.0),
                    hintText: 'TYPE COMMAND OR SAY "HEY PEPE"...',
                    hintStyle: TextStyle(
                      color: Color(0xFF474647),
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: _handleManualCommand,
                icon: const Icon(Icons.subdirectory_arrow_left, size: 18),
                color: primaryGreen,
              ),
            ],
          ),
          // Custom AI Processing Bottom Progress Bar on input field, per DESIGN.md
          if (isProcessing)
            const SizedBox(
              height: 2,
              child: LinearProgressIndicator(
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00E676)),
              ),
            ),
        ],
      ),
    );
  }
}

// Custom painter / helper for drawing the 3x3 Dot Grid brand pattern
class PepeAccentGrid extends StatelessWidget {
  const PepeAccentGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: 14,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(3, (_) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(3, (_) {
              return Container(
                width: 2,
                height: 2,
                decoration: const BoxDecoration(
                  color: Color(0xFF43A047),
                  shape: BoxShape.circle,
                ),
              );
            }),
          );
        }),
      ),
    );
  }
}
