import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const CancerClassifierApp());
}

class CancerClassifierApp extends StatelessWidget {
  const CancerClassifierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cancer Classifier',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? selectedImage;
  bool isLoading = false;

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        selectedImage = File(picked.path);
      });

      sendToAPI();
    }
  }

  Future<void> sendToAPI() async {
    if (selectedImage == null) return;

    setState(() => isLoading = true);

    final url = Uri.parse(
      "https://moheldamaty-cancer-backend-api.hf.space/predict",
    );

    final request = http.MultipartRequest("POST", url);
    request.files.add(await http.MultipartFile.fromPath("file", selectedImage!.path));

    try {
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      print("RAW Response: $responseBody");

      if (response.statusCode == 200) {
        final jsonData = json.decode(responseBody);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ResultScreen(
              cancerType: jsonData["cancer_type"],
              subclass: jsonData["subclass"] ?? "None",
              confidence: jsonData["confidence"],
              subclassConfidence: jsonData["subclass_confidence"],
            ),
          ),
        );
      } else {
        showError("Invalid response from backend");
      }
    } catch (e) {
      showError("Network error: $e");
    }

    setState(() => isLoading = false);
  }

  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Cancer Classifier"),
      ),
      body: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: pickImage,
              child: const Text("Upload Image"),
            ),
            const SizedBox(height: 20),
            selectedImage != null
                ? Image.file(selectedImage!, height: 200)
                : const Text("No image selected"),
          ],
        ),
      ),
    );
  }
}

class ResultScreen extends StatelessWidget {
  final String cancerType;
  final String subclass;
  final double confidence;
  final double? subclassConfidence;

  const ResultScreen({
    super.key,
    required this.cancerType,
    required this.subclass,
    required this.confidence,
    required this.subclassConfidence,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Prediction Result"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Cancer Type: $cancerType",
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text("Subclass: $subclass", style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 10),
                Text("Confidence: ${confidence.toStringAsFixed(3)}",
                    style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 10),
                Text("Subclass Confidence: "
                    "${subclassConfidence?.toStringAsFixed(3) ?? 'N/A'}",
                    style: const TextStyle(fontSize: 18)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
