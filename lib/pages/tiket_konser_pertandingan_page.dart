import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'event_detail_page.dart';

class TiketKonserPertandinganPage extends StatefulWidget {
  const TiketKonserPertandinganPage({Key? key}) : super(key: key);

  @override
  State<TiketKonserPertandinganPage> createState() =>
      _TiketKonserPertandinganPageState();
}

class _TiketKonserPertandinganPageState
    extends State<TiketKonserPertandinganPage> {
  int _selectedIndex = 0;
  final List<String> _categories = [
    'Semua',
    'Konser',
    'Pertandingan',
    'Event Lainnya'
  ];

  final List<Map<String, dynamic>> _events = [
    {
      'title': 'SO7 Reuni Konser',
      'date': '15 Desember 2024',
      'location': 'Stadion Utama Gelora Bung Karno',
      'price': 'Rp 350.000 - 2.500.000',
      'image': 'assets/images/SO7.jpg',
      'category': 'Konser',
      'available': true,
    },
    {
      'title': 'Persija vs Persib',
      'date': '22 Desember 2024',
      'location': 'Stadion Utama Gelora Bung Karno',
      'price': 'Rp 75.000 - 500.000',
      'image': 'assets/images/trainingsoccer.jpg',
      'category': 'Pertandingan',
      'available': true,
    },
    {
      'title': 'Coldplay Music of Spheres',
      'date': '25 Januari 2025',
      'location': 'Stadion Utama Gelora Bung Karno',
      'price': 'Rp 800.000 - 5.000.000',
      'image': 'assets/images/gdindoor.jpg',
      'category': 'Konser',
      'available': false,
    },
    {
      'title': 'Indonesia vs Thailand',
      'date': '10 Januari 2025',
      'location': 'Stadion Utama Gelora Bung Karno',
      'price': 'Rp 100.000 - 750.000',
      'image': 'assets/images/trainingsoccer.jpg',
      'category': 'Pertandingan',
      'available': true,
    },
  ];

  List<Map<String, dynamic>> get _filteredEvents {
    if (_selectedIndex == 0) return _events;
    final category = _categories[_selectedIndex];
    return _events.where((event) => event['category'] == category).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Image.asset(
              'assets/logo/sipelortix.png',
              height: 40,
            ),
            const SizedBox(width: 8),
            const Text(
              'SipelorTix',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Category Tabs
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(
                  _categories.length,
                  (index) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: ChoiceChip(
                      label: Text(_categories[index]),
                      selected: _selectedIndex == index,
                      onSelected: (selected) {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                      selectedColor: const Color(0xFF1E88E5),
                      labelStyle: TextStyle(
                        color: _selectedIndex == index
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Event List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredEvents.length,
              itemBuilder: (context, index) {
                final event = _filteredEvents[index];
                return EventCard(event: event);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class EventCard extends StatelessWidget {
  final Map<String, dynamic> event;

  const EventCard({Key? key, required this.event}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Image.asset(
              event['image'],
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),

          // Event Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: event['category'] == 'Konser'
                            ? Colors.purple[100]
                            : Colors.green[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        event['category'],
                        style: TextStyle(
                          fontSize: 12,
                          color: event['category'] == 'Konser'
                              ? Colors.purple[800]
                              : Colors.green[800],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (!event['available'])
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Sold Out',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  event['title'],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.calendar_today,
                        size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      event['date'],
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event['location'],
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      event['price'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E88E5),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: event['available']
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      EventDetailPage(event: event),
                                ),
                              );
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E88E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                      ),
                      child: const Text('Beli Tiket'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
