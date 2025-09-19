// Taxi Wait Predictor - Flutter (single-file example)
// Replace this file as lib/main.dart in a new Flutter project.
// pubspec.yaml should include: http: ^0.13.5

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const TaxiWaitApp());
}

class TaxiWaitApp extends StatelessWidget {
  const TaxiWaitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Taxi Wait Predictor',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const PredictorHome(),
    );
  }
}

class PredictorHome extends StatefulWidget {
  const PredictorHome({super.key});

  @override
  State<PredictorHome> createState() => _PredictorHomeState();
}

class _PredictorHomeState extends State<PredictorHome> {
  final _formKey = GlobalKey<FormState>();

  // API base URL (change to your backend). For Android emulator use 10.0.2.2
  String apiBase = 'https://1a6e7ff267e3.ngrok-free.app';

  // Form fields with some defaults
  int hour = 12;
  int dayOfWeek = 0; // 0=Mon
  String pickupArea = '';
  String trafficLevel = '';
  String rideType = '';
  String weather = '';
  int driversAvailable = 1;

  bool _isLoading = false;
  String? _lastResultText;

  // Simple history saved in memory
  final List<Map<String, dynamic>> _history = [];

  // Helper: call backend to get prediction
  Future<double?> _getPrediction() async {
    final url = Uri.parse('$apiBase/predict_json');

    // Build JSON payload (keys should match your backend expectation)
    final payload = {
      'hour': hour,
      'dayofweek_num': dayOfWeek,
      'Drivers_Available': driversAvailable,
      'Pickup_Area': pickupArea,
      'Traffic_Level': trafficLevel,
      'Ride_Type': rideType,
      'Weather': weather,
    };

    try {
      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        // Expecting JSON like: { "predicted_wait": 12.34 }
        if (data is Map && data.containsKey('predicted_wait')) {
          final val = data['predicted_wait'];
          if (val is num) return val.toDouble();
        }
        // Fallback: if backend returns 'prediction' or 'pred'
        if (data is Map && data.containsKey('prediction')) {
          final val = data['prediction'];
          if (val is num) return val.toDouble();
        }
        // If not in expected format
        throw Exception('Unexpected JSON format from server');
      } else {
        throw Exception('Server error: ${resp.statusCode} ${resp.reasonPhrase}');
      }
    } catch (e) {
      rethrow;
    }
  }

  void _onPredictPressed() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() {
      _isLoading = true;
      _lastResultText = null;
    });

    try {
      final double? pred = await _getPrediction();
      setState(() {
        _isLoading = false;
        if (pred != null) {
          _lastResultText = '${pred.toStringAsFixed(2)} minutes';
          _history.insert(0, {
            'ts': DateTime.now().toIso8601String(),
            'prediction': pred,
            'inputs': {
              'hour': hour,
              'day': dayOfWeek,
              'drivers': driversAvailable,
              'pickup': pickupArea,
              'traffic': trafficLevel,
              'ride': rideType,
              'weather': weather,
            }
          });
        } else {
          _lastResultText = 'No prediction received.';
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _lastResultText = 'Error: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Taxi Wait Predictor'),
      ),
      body: SafeArea(
        minimum: const EdgeInsets.all(12.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // API URL field so user can change endpoint easily
              Row(children: [
                Expanded(
                  child: TextFormField(
                    initialValue: apiBase,
                    decoration: const InputDecoration(
                      labelText: 'API Base URL',
                      helperText: 'Set to http://10.0.2.2:5000 for Android emulator',
                    ),
                    onChanged: (v) => apiBase = v.trim(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Apply'),
                )
              ]),

              const SizedBox(height: 12),

              Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Hour input via slider + display
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hour: $hour'),
                              Slider(
                                min: 0,
                                max: 23,
                                divisions: 23,
                                value: hour.toDouble(),
                                onChanged: (v) => setState(() => hour = v.round()),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Day of week
                    DropdownButtonFormField<int>(
                      value: dayOfWeek,
                      decoration: const InputDecoration(labelText: 'Day of week'),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Monday')),
                        DropdownMenuItem(value: 1, child: Text('Tuesday')),
                        DropdownMenuItem(value: 2, child: Text('Wednesday')),
                        DropdownMenuItem(value: 3, child: Text('Thursday')),
                        DropdownMenuItem(value: 4, child: Text('Friday')),
                        DropdownMenuItem(value: 5, child: Text('Saturday')),
                        DropdownMenuItem(value: 6, child: Text('Sunday')),
                      ],
                      onChanged: (v) => setState(() => dayOfWeek = v ?? 0),
                    ),

                    const SizedBox(height: 8),

                    // Drivers available
                    TextFormField(
                      initialValue: driversAvailable.toString(),
                      decoration: const InputDecoration(labelText: 'Drivers available (integer)'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.isEmpty) return null;
                        if (int.tryParse(v) == null) return 'Enter a valid integer';
                        return null;
                      },
                      onSaved: (v) => driversAvailable = int.tryParse(v ?? '') ?? driversAvailable,
                    ),

                    const SizedBox(height: 8),

                    // Pickup Area
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Pickup Area'),
                      onSaved: (v) => pickupArea = v?.trim() ?? '',
                    ),

                    const SizedBox(height: 8),

                    // Traffic Level
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Traffic Level'),
                      onSaved: (v) => trafficLevel = v?.trim() ?? '',
                    ),

                    const SizedBox(height: 8),

                    // Ride Type
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Ride Type'),
                      onSaved: (v) => rideType = v?.trim() ?? '',
                    ),

                    const SizedBox(height: 8),

                    // Weather
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Weather'),
                      onSaved: (v) => weather = v?.trim() ?? '',
                    ),

                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _onPredictPressed,
                            child: _isLoading
                                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Predict wait time'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              // reset inputs to defaults
                              hour = 12;
                              dayOfWeek = 0;
                              driversAvailable = 1;
                              pickupArea = '';
                              trafficLevel = '';
                              rideType = '';
                              weather = '';
                              _lastResultText = null;
                            });
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                          child: const Text('Reset'),
                        )
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Result box
                    if (_lastResultText != null)
                      Card(
                        color: Colors.blue.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Last prediction: $_lastResultText', style: const TextStyle(fontSize: 16)),
                              IconButton(
                                icon: const Icon(Icons.copy),
                                onPressed: () {
                                  // optionally copy to clipboard (requires clipboard package)
                                },
                              )
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 12),

                    const Text('Prediction history (local, this session):', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),

                    // History list
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _history.length,
                      itemBuilder: (context, idx) {
                        final item = _history[idx];
                        final t = DateTime.parse(item['ts']);
                        return ListTile(
                          dense: true,
                          title: Text('${item['prediction'].toStringAsFixed(2)} min'),
                          subtitle: Text('${t.hour}:${t.minute.toString().padLeft(2,'0')} - inputs: ${item['inputs']}'),
                        );
                      },
                    )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
