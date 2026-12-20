import 'package:flutter/material.dart';

final String kApiUrl = Uri.base.queryParameters['api'] ?? 'http://192.168.1.20:8000/api';
const kPrimary = Color(0xFFC2571F);

String tnd(num v) => '${v.toStringAsFixed(3)} TND';
double n(dynamic v) => double.tryParse('$v') ?? 0;