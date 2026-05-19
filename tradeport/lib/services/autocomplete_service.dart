import 'dart:convert';
import 'package:http/http.dart' as http;

class PlacesService {
  static const String apiKey = "AIzaSyATva8imkELiFCQ094Vcg95fNGhZ4BAGUQ";

  static Future<List<dynamic>> autocomplete(String input) async {
    final url = Uri.parse(
        "https://places.googleapis.com/v1/places:autocomplete");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": apiKey,
      },
      body: jsonEncode({
        "input": input,
        "locationBias": {
          "circle": {
            "center": {
              "latitude": -29.8587, // Durban
              "longitude": 31.0218
            },
            "radius": 50000.0
          }
        }
      }),
    );

    final data = json.decode(response.body);

    print("NEW API RESPONSE: $data");

    if (data['suggestions'] == null) return [];

    return data['suggestions'];
  }

  static Future<Map<String, dynamic>> getPlaceDetails(String placeId) async {
    final url = Uri.parse(
        "https://places.googleapis.com/v1/places/$placeId");

    final response = await http.get(
      url,
      headers: {
        "X-Goog-Api-Key": apiKey,
        "X-Goog-FieldMask":
        "displayName,formattedAddress,location",
      },
    );

    final data = json.decode(response.body);

    return data;
  }
}