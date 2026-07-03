import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';

/// Pantalla temporal mostrada mientras no hay contenido real que renderizar
/// (ej: antes de conectar Supabase o cuando un grupo aún no tiene datos).
/// Evita mostrar una pantalla en blanco.
class PlaceholderHomeScreen extends StatelessWidget {
  const PlaceholderHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.payments_outlined,
                size: 96,
                color: AppTheme.primaryColor.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 16),
              Text(
                'Finance Frends',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pronto podrás gestionar los gastos\nde tu grupo aquí',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
