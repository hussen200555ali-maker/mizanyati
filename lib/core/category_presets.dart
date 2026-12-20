import 'package:flutter/material.dart';

/// فئات افتراضية جاهزة (تُنشأ عند أول تشغيل).
///
/// nameKey يربط الفئة بمفتاح ترجمة، فتُترجم الفئات الافتراضية تلقائياً
/// عند تبديل اللغة، بينما يبقى الاسم العربي اسماً احتياطياً مخزناً.
class CategoryPreset {
  final String nameAr;
  final String nameKey;
  final String icon;
  final int color;
  final String type;

  const CategoryPreset(
      this.nameAr, this.nameKey, this.icon, this.color, this.type);
}

class CategoryPresets {
  static const List<CategoryPreset> all = [
    // ── مصروف ──
    CategoryPreset('طعام وشراب', 'cat_food', 'restaurant', 0xFFE07C5A, 'expense'),
    CategoryPreset('مواصلات', 'cat_transport', 'directions_bus', 0xFF5B8BD9, 'expense'),
    CategoryPreset('فواتير وخدمات', 'cat_bills', 'receipt_long', 0xFF8B7BD8, 'expense'),
    CategoryPreset('صحة', 'cat_health', 'favorite', 0xFFE05C7A, 'expense'),
    CategoryPreset('ترفيه', 'cat_fun', 'sports_esports', 0xFFF2A33C, 'expense'),
    CategoryPreset('تعليم', 'cat_education', 'school', 0xFF4C9A8B, 'expense'),
    CategoryPreset('ملابس', 'cat_clothes', 'checkroom', 0xFFB07BD8, 'expense'),
    CategoryPreset('منزل', 'cat_home', 'home', 0xFF7A9E7E, 'expense'),
    CategoryPreset('هدايا وصدقات', 'cat_gifts', 'card_giftcard', 0xFFD86FB1, 'expense'),
    CategoryPreset('شخصي', 'cat_personal', 'person', 0xFF6FA8DC, 'expense'),
    CategoryPreset('أخرى', 'cat_other', 'category', 0xFF9E9E9E, 'expense'),
    // ── دخل ──
    CategoryPreset('راتب', 'cat_salary', 'payments', 0xFF2E9E5B, 'income'),
    CategoryPreset('عمل حر', 'cat_freelance', 'work', 0xFF4C9A8B, 'income'),
    CategoryPreset('هدية', 'cat_gift_in', 'redeem', 0xFFD86FB1, 'income'),
    CategoryPreset('استثمار', 'cat_invest', 'trending_up', 0xFFE0A83C, 'income'),
    CategoryPreset('دخل آخر', 'cat_other_in', 'category', 0xFF9E9E9E, 'income'),
  ];
}

/// خريطة أسماء الأيقونات (تُخزَّن كنصوص في قاعدة البيانات).
const Map<String, IconData> categoryIcons = {
  'restaurant': Icons.restaurant,
  'local_cafe': Icons.local_cafe,
  'fastfood': Icons.fastfood,
  'shopping_cart': Icons.shopping_cart,
  'shopping_bag': Icons.shopping_bag,
  'directions_bus': Icons.directions_bus,
  'directions_car': Icons.directions_car,
  'local_taxi': Icons.local_taxi,
  'local_gas_station': Icons.local_gas_station,
  'flight': Icons.flight,
  'receipt_long': Icons.receipt_long,
  'bolt': Icons.bolt,
  'water_drop': Icons.water_drop,
  'wifi': Icons.wifi,
  'phone_iphone': Icons.phone_iphone,
  'favorite': Icons.favorite,
  'medical_services': Icons.medical_services,
  'medication': Icons.medication,
  'sports_esports': Icons.sports_esports,
  'movie': Icons.movie,
  'music_note': Icons.music_note,
  'celebration': Icons.celebration,
  'school': Icons.school,
  'menu_book': Icons.menu_book,
  'checkroom': Icons.checkroom,
  'home': Icons.home,
  'chair': Icons.chair,
  'card_giftcard': Icons.card_giftcard,
  'volunteer_activism': Icons.volunteer_activism,
  'person': Icons.person,
  'spa': Icons.spa,
  'fitness_center': Icons.fitness_center,
  'pets': Icons.pets,
  'payments': Icons.payments,
  'work': Icons.work,
  'redeem': Icons.redeem,
  'trending_up': Icons.trending_up,
  'savings': Icons.savings,
  'account_balance': Icons.account_balance,
  'credit_card': Icons.credit_card,
  'wallet': Icons.account_balance_wallet,
  'smartphone': Icons.smartphone,
  'flag': Icons.flag,
  'directions_run': Icons.directions_run,
  'airplanemode_active': Icons.airplanemode_active,
  'car_repair': Icons.car_repair,
  'diamond': Icons.diamond,
  'category': Icons.category,
};

IconData iconOf(String? name) =>
    categoryIcons[name] ?? Icons.category;

/// لوحة ألوان مقترحة للفئات والحسابات والأهداف.
const List<int> paletteColors = [
  0xFFE07C5A, 0xFFF2A33C, 0xFFE0C83C, 0xFF7DBE6A,
  0xFF2E9E5B, 0xFF4C9A8B, 0xFF5BB8C9, 0xFF5B8BD9,
  0xFF6FA8DC, 0xFF8B7BD8, 0xFFB07BD8, 0xFFD86FB1,
  0xFFE05C7A, 0xFF9E9E9E, 0xFF7A8A99, 0xFF8A6D52,
];
