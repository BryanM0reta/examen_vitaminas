import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() => runApp(VitaminApp());

class VitaminApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Vitamina Predict AI',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2, 
          margin: EdgeInsets.symmetric(vertical: 8)
        ),
      ),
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
  final String serverIP = '192.168.100.11'; 
  final _formKey = GlobalKey<FormState>();

  final Map<String, String> genderMap = {'Masculino': 'Male', 'Femenino': 'Female'};
  final Map<String, String> smokingMap = {'Nunca': 'Never', 'Ex-fumador': 'Former', 'Actual': 'Current'};
  final Map<String, String> alcoholMap = {'Ninguno': 'None', 'Moderado': 'Moderate', 'Frecuente': 'Heavy'};
  final Map<String, String> exerciseMap = {'Sedentario': 'Sedentary', 'Ligero': 'Light', 'Moderado': 'Moderate', 'Activo': 'Active'};
  final Map<String, String> dietMap = {'Omnívoro': 'Omnivore', 'Vegetariano': 'Vegetarian', 'Vegano': 'Vegan', 'Pescetariano': 'Pescatarian'};
  final Map<String, String> sunMap = {'Baja': 'Low', 'Media': 'Moderate', 'Alta': 'High'};

  Map<String, dynamic> formData = {
    'age': 30, 'gender': 'Male', 'bmi': 22.0, 
    'smoking_status': 'Never', 'alcohol_consumption': 'None', 
    'exercise_level': 'Moderate', 'diet_type': 'Omnivore', 
    'sun_exposure': 'Moderate', 'income_level': 'Middle', 
    'latitude_region': 'Mid', 
    'symptoms_count': 0,
    'has_night_blindness': 0, 'has_fatigue': 0, 'has_bleeding_gums': 0,
    'has_bone_pain': 0, 'has_muscle_weakness': 0, 'has_numbness_tingling': 0,
    'has_memory_problems': 0, 'has_pale_skin': 0,
    'vitamin_a_percent_rda': 100.0, 'vitamin_c_percent_rda': 100.0,
    'vitamin_d_percent_rda': 100.0, 'vitamin_e_percent_rda': 100.0,
    'vitamin_b12_percent_rda': 100.0, 'folate_percent_rda': 100.0,
    'calcium_percent_rda': 100.0, 'iron_percent_rda': 100.0,
    'hemoglobin_g_dl': 14.0, 'serum_vitamin_d_ng_ml': 30.0,
    'serum_vitamin_b12_pg_ml': 400.0, 'serum_folate_ng_ml': 15.0,
    'has_multiple_deficiencies': 0
  };

  String result = "";
  bool isLoading = false;
  List history = []; // Lista para almacenar el historial

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchHistory(); // Cargar historial al iniciar
  }

  // --- LÓGICA DE RED ---

  Future<void> fetchHistory() async {
    try {
      final response = await http.get(Uri.parse('http://$serverIP:5000/history'))
          .timeout(Duration(seconds: 5));
      if (response.statusCode == 200) {
        setState(() {
          history = jsonDecode(response.body);
        });
      }
    } catch (e) {
      print("Error cargando historial: $e");
    }
  }

  Future<void> makePrediction() async {
    setState(() => isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('http://$serverIP:5000/predict'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(formData),
      ).timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        setState(() {
          result = jsonDecode(response.body)['prediction'];
        });
        _showDialog("Resultado", "Diagnóstico sugerido: $result");
        fetchHistory(); // Actualizar historial tras predecir
      }
    } catch (e) {
      _showDialog("Error de Conexión", "No se pudo conectar al servidor en $serverIP");
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _showDialog(String title, String content) {
    showDialog(context: context, builder: (_) => AlertDialog(title: Text(title), content: Text(content), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text("OK"))]));
  }

  // --- INTERFAZ ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Vitamina Predict AI"),
        bottom: TabBar(controller: _tabController, tabs: [Tab(text: "Formulario"), Tab(text: "Historial")]),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildFormTab(), _buildHistoryTab()],
      ),
    );
  }

  Widget _buildFormTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildCard("Datos del Paciente", [
              _buildTextField("Edad", (v) => formData['age'] = int.tryParse(v) ?? 30),
              _buildTextField("IMC (BMI)", (v) => formData['bmi'] = double.tryParse(v) ?? 22.0),
              _buildDropdown("Género", genderMap, 'gender'),
            ]),
            _buildCard("Estilo de Vida", [
              _buildDropdown("Consumo de Alcohol", alcoholMap, 'alcohol_consumption'),
              _buildDropdown("Nivel de Ejercicio", exerciseMap, 'exercise_level'),
              _buildDropdown("Exposición Solar", sunMap, 'sun_exposure'),
            ]),
            _buildCard("Síntomas Clínicos", [
              _buildCheckbox("Ceguera Nocturna", 'has_night_blindness'),
              _buildCheckbox("Fatiga", 'has_fatigue'),
              _buildCheckbox("Sangrado de Encías", 'has_bleeding_gums'),
              _buildCheckbox("Dolor de Huesos", 'has_bone_pain'),
              _buildCheckbox("Debilidad Muscular", 'has_muscle_weakness'),
              _buildCheckbox("Piel Pálida", 'has_pale_skin'),
            ]),
            SizedBox(height: 20),
            isLoading 
              ? CircularProgressIndicator()
              : ElevatedButton(
                  onPressed: makePrediction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal, foregroundColor: Colors.white,
                    minimumSize: Size(double.infinity, 60),
                  ),
                  child: Text("CALCULAR DIAGNÓSTICO"),
                ),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (history.isEmpty) {
      return RefreshIndicator(
        onRefresh: fetchHistory,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Center(child: Text("No hay registros aún o servidor offline")),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: fetchHistory,
      child: ListView.builder(
        itemCount: history.length,
        itemBuilder: (context, index) {
          final item = history[index];
          return Card(
            margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              leading: Icon(Icons.history, color: Colors.teal),
              title: Text(item['prediction'] ?? "Sin diagnóstico"),
              subtitle: Text("Fecha: ${item['created_at']}"),
            ),
          );
        },
      ),
    );
  }

  // --- WIDGETS AUXILIARES ---

  Widget _buildCard(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
            Divider(),
            ...children
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, Function(String) onChange) {
    return TextFormField(
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      onChanged: onChange,
    );
  }

  Widget _buildDropdown(String label, Map<String, String> options, String key) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(labelText: label),
      value: formData[key],
      items: options.entries.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
      onChanged: (val) => setState(() => formData[key] = val),
    );
  }

  Widget _buildCheckbox(String label, String key) {
    return CheckboxListTile(
      title: Text(label),
      value: formData[key] == 1,
      contentPadding: EdgeInsets.zero,
      onChanged: (bool? value) {
        setState(() {
          formData[key] = value! ? 1 : 0;
          int count = 0;
          formData.forEach((k, v) { if(k.startsWith('has_') && v == 1) count++; });
          formData['symptoms_count'] = count;
        });
      },
    );
  }
}