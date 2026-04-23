import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(FocusPulseApp());

class FocusPulseApp extends StatelessWidget {
 @override
 Widget build(BuildContext context) {
   return MaterialApp(
     debugShowCheckedModeBanner: false,
     title: 'Focus Pulse',
     theme: ThemeData(
       fontFamily: 'Roboto', 
       colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple), 
       useMaterial3: true
     ),
     home: FocusHome(),
   );
 }
}

class SessionEntry {
 final String label, time;
 final int durationMinutes;
 SessionEntry({required this.label, required this.time, required this.durationMinutes});
}

enum TimerMode { focus, shortBreak, longBreak }

extension TimerModeX on TimerMode {
 String get label => this == TimerMode.focus ? 'Focus' : this == TimerMode.shortBreak ? 'Short Break' : 'Long Break';
 int get seconds => this == TimerMode.focus ? 1500 : this == TimerMode.shortBreak ? 300 : 900;
 Color get primaryColor => this == TimerMode.focus ? Color(0xFF534AB7) : this == TimerMode.shortBreak ? Color(0xFF1D9E75) : Color(0xFF0F6E56);
 Color get bgColor => this == TimerMode.focus ? Color(0xFFEEEDFE) : Color(0xFFE1F5EE);
}

class ArcPainter extends CustomPainter {
 final double progress;
 final Color arcColor, trackColor;
 ArcPainter({required this.progress, required this.arcColor, required this.trackColor});
 
 @override
 void paint(Canvas canvas, Size size) {
   final center = Offset(size.width / 2, size.height / 2);
   final radius = (size.width / 2) - 12;
   canvas.drawCircle(center, radius, Paint()..color = trackColor..style = PaintingStyle.stroke..strokeWidth = 10..strokeCap = StrokeCap.round);
   canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -pi / 2, 2 * pi * progress, false, Paint()..color = arcColor..style = PaintingStyle.stroke..strokeWidth = 10..strokeCap = StrokeCap.round);
 }
 
 @override
 bool shouldRepaint(ArcPainter old) => old.progress != progress || old.arcColor != arcColor;
}

class FocusHome extends StatefulWidget {
 @override
 _FocusHomeState createState() => _FocusHomeState();
}

class _FocusHomeState extends State<FocusHome> with SingleTickerProviderStateMixin {
 TimerMode _mode = TimerMode.focus;
 int _timeLeft = TimerMode.focus.seconds;
 Timer? _timer;
 bool _isRunning = false, _isPaused = false;
 int _sessions = 0, _totalMinutes = 0, _streak = 0, _bestStreak = 0;
 List<SessionEntry> _history = [];
 late AnimationController _pulseController;
 static const _quotes = [
   "The secret of getting ahead is getting started.",
   "Focus on being productive instead of busy.",
   "Deep work is the superpower of the 21st century.",
   "Small disciplines repeated with consistency lead to great achievements.",
   "Your future self will thank you for today's focus.",
 ];
 String _currentQuote = _quotes[0];
 
 @override
 void initState() {
   super.initState();
   _pulseController = AnimationController(vsync: this, duration: Duration(milliseconds: 1200))..repeat(reverse: true);
   _rotateQuote();
 }
 
 @override
 void dispose() { 
   _timer?.cancel(); 
   _pulseController.dispose(); 
   super.dispose();
 }
 
 void _startTimer() {
   if (_isRunning) return;
   setState(() { _isRunning = true; _isPaused = false; });
   _rotateQuote();
   _timer = Timer.periodic(Duration(seconds: 1), (t) {
     if (_timeLeft > 0) { setState(() => _timeLeft--); }
     else { t.cancel(); _onTimerComplete(); }
   });
 }
 
 void _pauseTimer() { _timer?.cancel(); setState(() { _isRunning = false; _isPaused = true; }); }
 
 void _resumeTimer() => _startTimer();
 
 void _resetTimer() { _timer?.cancel(); setState(() { _isRunning = false; _isPaused = false; _timeLeft = _mode.seconds; }); }
 
 void _onTimerComplete() {
   setState(() { _isRunning = false; _isPaused = false; });
   if (_mode == TimerMode.focus) {
     final now = TimeOfDay.now();
     final timeStr = '${now.hourOfPeriod}:${now.minute.toString().padLeft(2, '0')} ${now.period.name.toUpperCase()}';
     setState(() {
       _sessions++; _totalMinutes += 25; _streak++;
       if (_streak > _bestStreak) _bestStreak = _streak;
       _history.insert(0, SessionEntry(label: 'Session $_sessions', time: timeStr, durationMinutes: 25));
       if (_history.length > 8) _history.removeLast();
     });
     _showCompletionDialog('Focus session complete!', 'Great work! Take a short break.');
   } else {
     setState(() => _streak = 0);
     _showCompletionDialog('Break is over!', 'Ready for another focus block?');
   }
   Future.delayed(Duration(seconds: 1), () { if (mounted) setState(() => _timeLeft = _mode.seconds); });
 }
 
 void _setMode(TimerMode mode) { if (_isRunning) return; setState(() { _mode = mode; _timeLeft = mode.seconds; _isPaused = false; }); }
 
 void _rotateQuote() => setState(() => _currentQuote = _quotes[Random().nextInt(_quotes.length)]);
 
 void _showCompletionDialog(String title, String subtitle) {
   showDialog(context: context, builder: (_) => AlertDialog(
     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
     title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
     content: Text(subtitle),
     actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('OK', style: TextStyle(color: _mode.primaryColor)))],
   ));
 }
 
 String _formatTime() => '${(_timeLeft ~/ 60).toString().padLeft(2, '0')}:${(_timeLeft % 60).toString().padLeft(2, '0')}';
 
 double get _progress => 1 - (_timeLeft / _mode.seconds);
 
 @override
 Widget build(BuildContext context) {
   return Scaffold(
     backgroundColor: Color(0xFFF5F3FF),
     appBar: AppBar(title: Text('Focus Pulse', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20)), centerTitle: true, backgroundColor: Color(0xFF534AB7), elevation: 0),
     body: SingleChildScrollView(
       padding: EdgeInsets.all(16),
       child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
         _buildInfoCard(), SizedBox(height: 14), _buildModePills(), SizedBox(height: 14),
         _buildTimerCircle(), SizedBox(height: 20), _buildButtons(), SizedBox(height: 20),
         _buildStatsRow(), SizedBox(height: 14), _buildQuoteCard(), SizedBox(height: 14),
         _buildHistoryCard(), SizedBox(height: 20),
       ]),
     ),
   );
 }
 
 Widget _buildInfoCard() {
   return Container(
     padding: EdgeInsets.all(14),
     decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12, width: 0.5)),
     child: Row(children: [
       CircleAvatar(backgroundColor: Color(0xFFEEEDFE), radius: 24, child: Text('KS', style: TextStyle(color: Color(0xFF3C3489), fontWeight: FontWeight.bold, fontSize: 15))),
       SizedBox(width: 12),
       Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
         Text('Focus Pulse', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
         Text('Developed by Kusumba Sai Abhinav', style: TextStyle(color: Colors.black54, fontSize: 13)),
         Text('Roll No: 160124737045', style: TextStyle(color: Colors.black45, fontSize: 12)),
       ]),
     ]),
   );
 }
 
 Widget _buildModePills() {
   return Row(children: TimerMode.values.map((m) {
     final active = _mode == m;
     return Expanded(child: GestureDetector(onTap: () => _setMode(m), child: AnimatedContainer(
       duration: Duration(milliseconds: 200), margin: EdgeInsets.symmetric(horizontal: 4), padding: EdgeInsets.symmetric(vertical: 9),
       decoration: BoxDecoration(color: active ? m.bgColor : Colors.white, border: Border.all(color: active ? m.primaryColor : Colors.black12, width: active ? 1.5 : 0.5), borderRadius: BorderRadius.circular(99)),
       child: Text(m.label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: active ? FontWeight.bold : FontWeight.normal, color: active ? m.primaryColor : Colors.black54)),
     )));
   }).toList());
 }
 
 Widget _buildTimerCircle() {
   return Center(child: AnimatedBuilder(animation: _pulseController, builder: (_, __) {
     final pulse = _isRunning ? 1.0 + _pulseController.value * 0.015 : 1.0;
     return Transform.scale(scale: pulse, child: SizedBox(width: 220, height: 220, child: Stack(alignment: Alignment.center, children: [
       CustomPaint(size: Size(220, 220), painter: ArcPainter(progress: _progress, arcColor: _mode.primaryColor, trackColor: Colors.black12)),
       Container(width: 188, height: 188,
         decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: [BoxShadow(color: _mode.primaryColor.withOpacity(0.12), blurRadius: 18, spreadRadius: 2)]),
         child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
           Text(_formatTime(), style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: _mode.primaryColor, letterSpacing: 1)),
           SizedBox(height: 4),
           Text(_mode.label, style: TextStyle(fontSize: 13, color: Colors.black45, fontWeight: FontWeight.w500)),
           SizedBox(height: 2),
           Text(_isRunning ? (_mode == TimerMode.focus ? 'In focus...' : 'Resting...') : (_isPaused ? 'Paused' : 'Ready'), style: TextStyle(fontSize: 11, color: Colors.black38)),
         ]),
       ),
     ])));
   }));
 }
 
 Widget _buildButtons() {
   return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
     if (!_isRunning && !_isPaused) _actionBtn('Start', Color(0xFF534AB7), _startTimer),
     if (_isRunning) _actionBtn('Pause', Color(0xFFBA7517), _pauseTimer),
     if (_isPaused) ...[ _actionBtn('Resume', Color(0xFF534AB7), _resumeTimer), SizedBox(width: 12)],
     SizedBox(width: 12),
     _actionBtn('Reset', Colors.black38, _resetTimer, outlined: true),
   ]);
 }
 
 Widget _actionBtn(String label, Color color, VoidCallback onTap, {bool outlined = false}) {
   return ElevatedButton(onPressed: onTap, style: ElevatedButton.styleFrom(
     backgroundColor: outlined ? Colors.white : color, foregroundColor: outlined ? color : Colors.white,
     side: BorderSide(color: outlined ? color : Colors.transparent), elevation: 0,
     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
     padding: EdgeInsets.symmetric(horizontal: 28, vertical: 13),
     textStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
   ), child: Text(label));
 }
 
 Widget _buildStatsRow() {
   Widget statBox(String label, String value) => Expanded(child: Container(
     padding: EdgeInsets.symmetric(vertical: 14),
     decoration: BoxDecoration(color: Color(0xFFF0EFFE), borderRadius: BorderRadius.circular(12)),
     child: Column(children: [
       Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF3C3489))),
       SizedBox(height: 3),
       Text(label, style: TextStyle(fontSize: 11, color: Colors.black45)),
     ]),
   ));
   return Row(children: [statBox('Sessions', '$_sessions'), SizedBox(width: 10), statBox('Min focused', '$_totalMinutes'), SizedBox(width: 10), statBox('Best streak', '$_bestStreak')]);
 }
 
 Widget _buildQuoteCard() {
   return Container(
     padding: EdgeInsets.all(14),
     decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12, width: 0.5)),
     child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
       Row(children: [Icon(Icons.format_quote_rounded, color: Color(0xFF534AB7), size: 18), SizedBox(width: 6), Text('Motivation', style: TextStyle(fontSize: 11, color: Colors.black45, letterSpacing: 0.6, fontWeight: FontWeight.w600))]),
       SizedBox(height: 8),
       Text('"$_currentQuote"', style: TextStyle(fontSize: 14, color: Colors.black54, fontStyle: FontStyle.italic, height: 1.6)),
       SizedBox(height: 10),
       GestureDetector(onTap: _rotateQuote, child: Text('New quote →', style: TextStyle(fontSize: 12, color: Color(0xFF534AB7), fontWeight: FontWeight.w500))),
     ]),
   );
 }
 
 Widget _buildHistoryCard() {
   return Container(
     padding: EdgeInsets.all(14),
     decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12, width: 0.5)),
     child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
       Row(children: [Icon(Icons.history_rounded, color: Color(0xFF534AB7), size: 18), SizedBox(width: 6), Text('Session History', style: TextStyle(fontSize: 11, color: Colors.black45, letterSpacing: 0.6, fontWeight: FontWeight.w600))]),
       SizedBox(height: 10),
       if (_history.isEmpty) Text('No sessions yet. Start your first focus block.', style: TextStyle(fontSize: 13, color: Colors.black38))
       else Column(children: _history.map((e) => Padding(
         padding: EdgeInsets.symmetric(vertical: 6),
         child: Row(children: [
           Container(width: 32, height: 32, decoration: BoxDecoration(color: Color(0xFFEEEDFE), shape: BoxShape.circle), child: Icon(Icons.check_rounded, color: Color(0xFF534AB7), size: 16)),
           SizedBox(width: 10),
           Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             Text(e.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
             Text(e.time, style: TextStyle(fontSize: 11, color: Colors.black45)),
           ])),
           Container(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Color(0xFFEAF3DE), borderRadius: BorderRadius.circular(99)),
             child: Text('${e.durationMinutes} min', style: TextStyle(fontSize: 11, color: Color(0xFF27500A), fontWeight: FontWeight.w600))),
         ]),
       )).toList()),
     ]),
   );
 }
}
