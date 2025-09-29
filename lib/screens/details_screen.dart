// lib/screens/details_screen.dart

import 'package:flutter/material.dart';
import '../../models/details_model.dart'; // Импортируем нашу модель

class DetailsScreen extends StatelessWidget {
  final CompanyDetails details;

  const DetailsScreen({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(details.name), // Название компании в заголовке
        backgroundColor: Colors.blueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView( // ListView удобен, если данных много
          children: [
            _buildDetailRow('Полное название', details.name),
            _buildDetailRow('ИНН', details.inn),
            _buildDetailRow('ОГРН', details.ogrn),
            _buildDetailRow('Юридический адрес', details.address),
            _buildDetailRow('Генеральный директор', details.director),
          ],
        ),
      ),
    );
  }

  // Вспомогательный виджет для красивого отображения строки "Ключ: Значение"
  Widget _buildDetailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(), // Разделитель для наглядности
        ],
      ),
    );
  }
}