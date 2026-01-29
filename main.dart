import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() => runApp(VitaminApp());

class VitaminApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Predicción Vitaminas',
      theme: ThemeData(primarySwatch: Colors.teal),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final String serverIP = '10.0.2.2'; // IP para emulador Android, cambiar por tu IP real
  
  // Controladores y estados
  final _formKey = GlobalKey<FormState>();
  Map<String, dynamic> formData = {
    'age': 30, 'gender': 'Male', 'bmi': 22.0, 'smoking_status': 'Never',
    'alcohol_consumption': 'None', 'exercise_level': 'Moderate',
    'diet_type': 'Omnivore', 'sun_exposure': 'Moderate',
    'income_level': 'Middle', 'latitude_region': 'Mid',
    'vitamin_a_percent_rda': 100.0, 'vitamin_c_percent_rda': 100.0,
    'vitamin_d_percent_rda': 100.0, 'vitamin_e_percent_rda': 100.0,
    'vitamin_b12_percent_rda': 100.0, 'folate_percent_rda': 100.0,
    'calcium_percent_rda': 100.0, 'iron_percent_rda': 100.0,
    'hemoglobin_g_dl': 14.0, 'serum_vitamin_d_ng_ml': 30.0,
    'serum_vitamin_b12_pg_ml': 400.0, 'serum_folate_ng_ml': 15.0,
    'symptoms_count': 0, 'has_night_blindness': 0, 'has_fatigue': 0,
    'has_bleeding_gums': 0, 'has_bone_pain': 0, 'has_muscle_weakness': 0,
    'has_numbness_tingling': 0, 'has_memory_problems': 0, 'has_pale_skin': 0,
    'has_multiple_deficiencies': 0
  };

  // Mapeos Español -> Inglés (Backend)
  final Map<String, String> genderMap = {'Masculino': 'Male', 'Femenino': 'Female'};
  final Map<String, String> smokingMap = {'Nunca': 'Never', 'Ex-fumador': 'Former', 'Actual': 'Current'};
  final Map<String, String> dietMap = {'Omnívoro': 'Omnivore', 'Vegetariano': 'Vegetarian', 'Vegano': 'Vegan', 'Pescetariano': 'Pescatarian'};
  
  String result = "";
  List history = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchHistory();
  }

  Future<void> makePrediction() async {
    final response = await http.post(
      Uri.parse('http://$serverIP:5000/predict'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(formData),
    );
    if (response.statusCode == 200) {
      setState(() {
        result = jsonDecode(response.body)['prediction'];
      });
      fetchHistory();
    }
  }

  Future<void> fetchHistory() async {
    final response = await http.get(Uri.parse('http://$serverIP:5000/history'));
    if (response.statusCode == 200) {
      setState(() {
        history = jsonDecode(response.body);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Vitamina Predict AI"),
        bottom: TabBar(
          controller: _tabController,
          tabs: [Tab(text: "Predicción"), Tab(text: "Historial")],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPredictTab(),
          _buildHistoryTab(),
        ],
      ),
    );
  }

  Widget _buildPredictTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text("Datos del Paciente", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    _buildDropdown("Género", genderMap, 'gender'),
                    _buildDropdown("Estado Fumador", smokingMap, 'smoking_status'),
                    _buildDropdown("Dieta", dietMap, 'diet_type'),
                    TextFormField(
                      decoration: InputDecoration(labelText: "Edad"),
                      keyboardType: TextInputType.number,
                      onChanged: (v) => formData['age'] = int.tryParse(v) ?? 0,
                    ),
                    TextFormField(
                      decoration: InputDecoration(labelText: "IMC (BMI)"),
                      keyboardType: TextInputType.number,
                      onChanged: (v) => formData['bmi'] = double.tryParse(v) ?? 0.0,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: makePrediction,
              child: Text("Realizar Diagnóstico"),
              style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 50)),
            ),
            if (result.isNotEmpty)
              Card(
                color: Colors.teal.shade50,
                margin: EdgeInsets.only(top: 20),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: FittedBox(
                    child: Text("Resultado: $result", style: TextStyle(fontSize: 24, color: Colors.teal)),
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, Map<String, String> options, String key) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(labelText: label),
      value: options.values.firstWhere((element) => element == formData[key]),
      items: options.entries.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
      onChanged: (val) => setState(() => formData[key] = val),
    );
  }

  Widget _buildHistoryTab() {
    return ListView.builder(
      itemCount: history.length,
      itemBuilder: (context, index) {
        final item = history[index];
        return Card(
          margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: ListTile(
            title: Text("Diagnóstico: ${item['prediction']}"),
            subtitle: Text("Fecha: ${item['created_at']}"),
            trailing: Icon(Icons.chevron_right),
          ),
        );
      },
    );
  }
}
