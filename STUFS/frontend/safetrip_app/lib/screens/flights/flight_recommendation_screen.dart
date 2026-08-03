// lib/screens/flights/flight_recommendation_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';

class FlightRecommendationScreen extends StatefulWidget {
  const FlightRecommendationScreen({super.key});

  @override
  State<FlightRecommendationScreen> createState() => _FlightRecommendationScreenState();
}

class _FlightRecommendationScreenState extends State<FlightRecommendationScreen> {
  final _originController = TextEditingController(text: 'ISB');
  final _destinationController = TextEditingController(text: 'LHR');
  final _airlineController = TextEditingController();
  String? _originIata = 'ISB';
  String? _destinationIata = 'LHR';
  int _passengerCount = 1;
  String? _cabinClass;
  String _selectedDuration = '1 Week';
  bool _loading = false;
  List<Map<String, dynamic>> _flights = [];
  String? _error;

  static const List<String> _durationOptions = [
    '1 Week',
    '2 Weeks',
    '1 Month',
    '3 Months',
  ];

  String _extractIata(String value) {
    final regex = RegExp(r'\(([A-Z]{3})\)');
    final match = regex.firstMatch(value);
    if (match != null) {
      return match.group(1) ?? value.trim().toUpperCase();
    }
    return value.trim().toUpperCase();
  }

  void _setAirportSelection(TextEditingController controller, String iata, String label) {
    controller.text = label;
    if (controller == _originController) {
      _originIata = iata;
    } else {
      _destinationIata = iata;
    }
  }

  Future<void> _searchFlights() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final dio = Dio();
      final origin = _originIata ?? _extractIata(_originController.text);
      final destination = _destinationIata ?? _extractIata(_destinationController.text);
      final response = await dio.get(
        '${AppConstants.baseUrl}/flights',
        queryParameters: {
          if (origin.isNotEmpty) 'origin_iata': origin,
          if (destination.isNotEmpty) 'destination_iata': destination,
          if (_selectedDuration.isNotEmpty) 'duration': _selectedDuration,
          if (_airlineController.text.trim().isNotEmpty) 'airline': _airlineController.text.trim(),
          if (_passengerCount > 0) 'passengers': _passengerCount,
          if (_cabinClass != null && _cabinClass!.isNotEmpty) 'cabin_class': _cabinClass,
          'limit': 50,
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _flights = List<Map<String, dynamic>>.from(response.data ?? []);
        });
      } else {
        throw Exception('Unable to fetch flights');
      }
    } catch (e) {
      String message = 'Could not load flights. Please verify the backend and Ignav API key.';
      if (e is DioException && e.response?.statusCode == 502) {
        final detail = e.response?.data is Map ? e.response?.data['detail'] : null;
        if (detail is String && detail.isNotEmpty) {
          message = detail;
        }
      }
      setState(() {
        _error = message;
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _searchAirports(String q) async {
    try {
      final dio = Dio();
      final resp = await dio.get('${AppConstants.baseUrl}/flights/airports', queryParameters: {'q': q, 'limit': 10});
      if (resp.statusCode == 200) {
        return (resp.data as List).map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _pickAirport(TextEditingController controller) async {
    String query = controller.text.trim();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: MediaQuery.of(context).viewInsets + const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      autofocus: true,
                      decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search airports by name or IATA'),
                      onChanged: (value) {
                        query = value.trim();
                        setModalState(() {});
                      },
                    ),
                  ),
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.5,
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: _searchAirports(query),
                      builder: (context, snap) {
                        final list = snap.data ?? [];
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (list.isEmpty) {
                          return const Center(child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('No airports found.'),
                          ));
                        }
                        return ListView.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final a = list[i];
                            final label = '${a['name'] ?? ''} (${a['iata'] ?? ''}) - ${a['city'] ?? ''}, ${a['country'] ?? ''}';
                            return ListTile(
                              title: Text(label),
                              onTap: () {
                                _setAirportSelection(controller, (a['iata'] ?? '').toString(), label);
                                Navigator.pop(context);
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flight Recommendations')),
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSearchCard(),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              )
            else if (_flights.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('No flights found. Try a different route or date.'),
              )
            else
              ..._flights.map((flight) => _buildFlightCard(flight)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _originController,
              decoration: const InputDecoration(labelText: 'Origin', hintText: 'Search origin airport', suffixIcon: Icon(Icons.flight)),
              onTap: () => _pickAirport(_originController),
              onChanged: (_) {
                _originIata = null;
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _destinationController,
              decoration: const InputDecoration(labelText: 'Destination', hintText: 'Search destination airport', suffixIcon: Icon(Icons.flight_land)),
              onTap: () => _pickAirport(_destinationController),
              onChanged: (_) {
                _destinationIata = null;
              },
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Duration'),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedDuration,
                  isExpanded: true,
                  items: _durationOptions.map((value) {
                    return DropdownMenuItem(value: value, child: Text(value));
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedDuration = value;
                      });
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _airlineController,
              decoration: const InputDecoration(labelText: 'Airline (optional)', hintText: 'Emirates'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Cabin class'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _cabinClass,
                        hint: const Text('Any'),
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'economy', child: Text('Economy')),
                          DropdownMenuItem(value: 'premium_economy', child: Text('Premium Economy')),
                          DropdownMenuItem(value: 'business', child: Text('Business')),
                          DropdownMenuItem(value: 'first', child: Text('First')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _cabinClass = value;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Passengers'),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: _passengerCount > 1
                              ? () => setState(() => _passengerCount--)
                              : null,
                        ),
                        Expanded(child: Text('$_passengerCount')),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _passengerCount < 9
                              ? () => setState(() => _passengerCount++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _searchFlights,
                child: const Text('Search Flights'),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildFlightCard(Map<String, dynamic> flight) {
    final price = flight['price'] != null ? '${flight['currency'] ?? 'USD'} ${flight['price']}' : 'N/A';
    final airline = flight['airline'] ?? 'Unknown Airline';
    final airlineLogo = flight['airline_logo'] as String?;
    final route = '${flight['departure_airport_name'] ?? flight['departure_airport'] ?? "?"} → ${flight['arrival_airport_name'] ?? flight['arrival_airport'] ?? "?"}';
    final departure = flight['departure_time'] ?? 'N/A';
    final arrival = flight['arrival_time'] ?? 'N/A';
    final duration = flight['duration'] ?? 'N/A';
    final stops = flight['stops'] ?? 0;
    final cabin = flight['cabin_class'] ?? 'Any';
    final baggage = flight['baggage_allowance'] ?? 'Not available';
    final aircraft = flight['aircraft'] ?? 'Unknown';
    final bookingStatus = flight['booking_status'] ?? 'Unknown';
    final terminals = <String>[];
    if (flight['departure_terminal'] != null) terminals.add('D ${flight['departure_terminal']}');
    if (flight['arrival_terminal'] != null) terminals.add('A ${flight['arrival_terminal']}');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (airlineLogo != null && airlineLogo.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      airlineLogo,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.flight, size: 48, color: AppColors.primary),
                    ),
                  )
                else
                  const Icon(Icons.flight, size: 48, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(airline, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('Flight ${flight['flight_number'] ?? '-'}', style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(route, style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('Stops: $stops', style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text('Depart: $departure', style: const TextStyle(fontWeight: FontWeight.w600))),
                Expanded(child: Text('Arrive: $arrival', style: const TextStyle(fontWeight: FontWeight.w600))),
              ],
            ),
            const SizedBox(height: 6),
            if (terminals.isNotEmpty)
              Text(terminals.join(' · '), style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 8),
            Text('Duration: $duration'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _infoChip('Cabin', cabin),
                _infoChip('Aircraft', aircraft),
                _infoChip('Baggage', baggage.toString()),
                _infoChip('Status', bookingStatus),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: Text('Price: $price', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                if (flight['booking_link'] != null)
                  TextButton(
                    onPressed: () async {
                      final url = Uri.tryParse(flight['booking_link'] as String);
                      if (url != null && await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                    child: const Text('Book'),
                  ),
              ],
            ),
            if (flight['layover_details'] != null)
              Text('Layover: ${flight['layover_details']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('$label: $value', style: const TextStyle(fontSize: 12)),
    );
  }
}
