import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  // ================= CONTROLLERS =================
  TextEditingController latController = TextEditingController();
  TextEditingController lonController = TextEditingController();
  TextEditingController usdController = TextEditingController();
  TextEditingController chatController = TextEditingController();

  // ================= DATA =================
  String country = "";
  String currency = "";
  String conversionResult = "";

  double? rateValue;

  // 🔥 CHAT MEMORY
  List<Map<String, String>> messages = [];

  // ================= LOCATION + CURRENCY =================
  Future<void> fetchLocationData() async {
    try {
      String lat = latController.text.trim();
      String lon = lonController.text.trim();

      final geoRes = await http.get(Uri.parse(
          "https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$lat&longitude=$lon"));

      var geoData = jsonDecode(geoRes.body);

      country = geoData["countryName"];
      String code = geoData["countryCode"];

      final currencyRes = await http.get(Uri.parse(
          "https://restcountries.com/v3.1/alpha/$code"));

      var currencyData = jsonDecode(currencyRes.body);

      var currencies = currencyData[0]["currencies"];
      currency = currencies.keys.first;

      final rateRes =
      await http.get(Uri.parse("https://open.er-api.com/v6/latest/USD"));

      var rateData = jsonDecode(rateRes.body);

      rateValue = rateData["rates"][currency];

      setState(() {});
    } catch (e) {
      setState(() {
        country = "Error";
        currency = "Error";
      });
    }
  }

  // ================= CURRENCY CONVERTER =================
  void convertCurrency() {
    double usd = double.tryParse(usdController.text) ?? 0;

    if (rateValue != null) {
      double result = usd * rateValue!;
      conversionResult =
      "$usd USD = ${result.toStringAsFixed(2)} $currency";
    } else {
      conversionResult = "Fetch location first";
    }

    setState(() {});
  }

  Future<void> sendMessage() async {
    final apiKey = "AIzaSyC4RiS1pioT8zL5W34Dl5z2LXI5_HhfLVE";

    String userText = chatController.text.trim();

    if (userText.isEmpty) return; // 🔴 FIX 1

    setState(() {
      messages.add({"role": "user", "text": userText});
    });

    chatController.clear();

    final url = Uri.parse(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey");

    // 🔥 FIX 2: Proper format
    List contents = [];

    for (var msg in messages) {
      contents.add({
        "role": msg["role"] == "user" ? "user" : "model",
        "parts": [
          {"text": msg["text"]}
        ]
      });
    }

    final body = {
      "contents": contents
    };

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );

    print(response.body); // 🔥 DEBUG IMPORTANT

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      String reply =
      data["candidates"][0]["content"]["parts"][0]["text"];

      setState(() {
        messages.add({"role": "model", "text": reply});
      });
    } else {
      setState(() {
        messages.add({
          "role": "model",
          "text": "Error ${response.statusCode}: Check API key or format"
        });
      });
    }
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Smart App"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [

            // ================= LOCATION =================
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  const Text("📍 Location Section",
                      style: TextStyle(fontWeight: FontWeight.bold)),

                  TextField(
                    controller: latController,
                    decoration:
                    const InputDecoration(labelText: "Latitude"),
                  ),

                  TextField(
                    controller: lonController,
                    decoration:
                    const InputDecoration(labelText: "Longitude"),
                  ),

                  ElevatedButton(
                      onPressed: fetchLocationData,
                      child: const Text("Get Data")),

                  Text("Country: $country"),
                  Text("Currency: $currency"),
                ],
              ),
            ),

            const Divider(),

            // ================= CURRENCY =================
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  const Text("💱 Converter"),

                  TextField(
                    controller: usdController,
                    decoration:
                    const InputDecoration(labelText: "USD Amount"),
                  ),

                  ElevatedButton(
                      onPressed: convertCurrency,
                      child: const Text("Convert")),

                  Text(conversionResult),
                ],
              ),
            ),

            const Divider(),

            // ================= CHAT =================
            const Text("🤖 Gemini Chat",
                style: TextStyle(fontWeight: FontWeight.bold)),

            SizedBox(
              height: 300,
              child: ListView.builder(
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];

                  return Align(
                    alignment: msg["role"] == "user"
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.all(5),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: msg["role"] == "user"
                            ? Colors.blue
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(msg["text"] ?? ""),
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: chatController,
                      decoration:
                      const InputDecoration(hintText: "Ask something"),
                    ),
                  ),
                  IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(Icons.send),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}