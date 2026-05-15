import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class PricePredictionScreen extends StatefulWidget {
  const PricePredictionScreen({super.key});

  @override
  State<PricePredictionScreen> createState() => _PricePredictionScreenState();
}

class _PricePredictionScreenState extends State<PricePredictionScreen> {
  // For Android Emulator use 10.0.2.2 to reach your computer's localhost.
  // If you run on a real phone, replace with your PC's LAN IP (e.g. http://192.168.1.20:5000)
  static const String _baseUrl = 'http://10.0.2.2:5000';

  bool _loading = false;
  String? _error;

  List<String> _spices = const [];
  String? _selectedSpice;

  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _loadSpices();
  }

  Future<void> _loadSpices() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await http.get(Uri.parse('$_baseUrl/spices'));
      if (res.statusCode != 200) {
        throw Exception('Server error ${res.statusCode}');
      }
      final List<dynamic> data = jsonDecode(res.body);
      final spices = data.map((e) => e.toString()).toList();

      setState(() {
        _spices = spices;
        _selectedSpice = spices.isNotEmpty ? spices.first : null;
      });
    } catch (e) {
      setState(() => _error = 'Could not load spices. Is the backend running?\n$e');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _predictNext() async {
    if (_selectedSpice == null) return;

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final uri = Uri.parse('$_baseUrl/predict_next').replace(queryParameters: {
        'spice': _selectedSpice!,
      });

      final res = await http.get(uri);
      if (res.statusCode != 200) {
        final body = res.body;
        throw Exception('Prediction failed (${res.statusCode}): $body');
      }
      setState(() => _result = jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // _backendHintCard(),
                    const SizedBox(height: 16),
                    _buildSelectionCard(),
                    const SizedBox(height: 16),
                    if (_loading) ...[
                      _buildLoadingCard(),
                      const SizedBox(height: 16),
                    ],
                    if (_error != null) ...[
                      _errorCard(_error!),
                      const SizedBox(height: 16),
                    ],
                    if (_result != null) _resultCard(_result!),
                    if (!_loading && _error == null && _result == null)
                      _buildEmptyState(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF2563EB),
            Color(0xFF06B6D4),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Price Prediction',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              CircleAvatar(
                radius: 18,
                backgroundColor: Color(0x33FFFFFF),
                child: Icon(
                  Icons.trending_up_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Select a spice and estimate the next month market price using your prediction backend.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  // Widget _backendHintCard() {
  //   return Container(
  //     padding: const EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: const Color(0xFFEFF6FF),
  //       borderRadius: BorderRadius.circular(20),
  //       border: Border.all(color: const Color(0xFFBFDBFE)),
  //     ),
  //     child: const Row(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Icon(
  //           Icons.info_outline_rounded,
  //           color: Color(0xFF2563EB),
  //         ),
  //         SizedBox(width: 12),
  //         Expanded(
  //           child: Text(
  //             'Backend URL is set to http://10.0.2.2:8000 for Android emulator usage. If you run this app on a real phone, change _baseUrl to your PC IP address.',
  //             style: TextStyle(
  //               color: Color(0xFF1D4ED8),
  //               height: 1.45,
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildSelectionCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Spice',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a spice category and generate a price estimate for the next month.',
            style: TextStyle(
              fontSize: 13.5,
              color: Color(0xFF6B7280),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedSpice,
            items: _spices
                .map(
                  (s) => DropdownMenuItem(
                    value: s,
                    child: Text(_prettySpice(s)),
                  ),
                )
                .toList(),
            onChanged: _loading ? null : (v) => setState(() => _selectedSpice = v),
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            decoration: InputDecoration(
              labelText: 'Select spice',
              prefixIcon: const Icon(Icons.spa_rounded),
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: Color(0xFF2563EB),
                  width: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: (_loading || _selectedSpice == null) ? null : _predictNext,
              icon: const Icon(Icons.auto_graph_rounded),
              label: const Text(
                'Predict Next Month',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE5E7EB),
                disabledForegroundColor: const Color(0xFF9CA3AF),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Generating forecast...',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1D4ED8),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Fetching spice data and calculating the next month price prediction.',
            style: TextStyle(
              color: Color(0xFF2563EB),
              height: 1.45,
            ),
          ),
          SizedBox(height: 14),
          LinearProgressIndicator(
            minHeight: 8,
            borderRadius: BorderRadius.all(Radius.circular(99)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.query_stats_rounded,
            size: 46,
            color: Color(0xFF2563EB),
          ),
          SizedBox(height: 14),
          Text(
            'No prediction yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Choose a spice and generate the next month price forecast to view market insights.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF6B7280),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard(String msg) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultCard(Map<String, dynamic> r) {
    final spice = _prettySpice((r['spice'] ?? '').toString());
    final lastKnown = (r['last_known_month'] ?? '').toString();
    final nextMonth = (r['next_month'] ?? '').toString();
    final lag1 = (r['lag1'] ?? '').toString();
    final lag2 = (r['lag2'] ?? '').toString();
    final pred = (r['prediction_rs_per_kg'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            spice,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Predicted Price',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Rs $pred / kg',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Estimated market value for the next month.',
                  style: TextStyle(
                    color: Color(0xFF2563EB),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _infoRow('Last known month', lastKnown),
          _infoRow('Next month', nextMonth),
          const SizedBox(height: 8),
          const Divider(height: 24),
          _infoRow('Lag1 (last month)', 'Rs $lag1 / kg'),
          _infoRow('Lag2 (2 months ago)', 'Rs $lag2 / kg'),
        ],
      ),
    );
  }

  Widget _infoRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              k,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF374151),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _prettySpice(String s) {
    return s.replaceAll('_rs_per_kg', '').replaceAll('_', ' ').trim();
  }
}
