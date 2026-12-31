import 'package:flutter/material.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/Core/utils/time_format.dart';

class TimePickerField extends StatelessWidget {
  const TimePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  Future<void> _pickTime(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value.trim());
    final hour = int.tryParse(match?.group(1) ?? '');
    final minute = int.tryParse(match?.group(2) ?? '');
    final initialTime =
        hour != null &&
            minute != null &&
            hour >= 0 &&
            hour < 24 &&
            minute >= 0 &&
            minute < 60
        ? TimeOfDay(hour: hour, minute: minute)
        : TimeOfDay.now();

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked == null) return;

    onChanged(
      '${picked.hour.toString().padLeft(2, '0')}:'
      '${picked.minute.toString().padLeft(2, '0')}:00',
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => _pickTime(context),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(
          Icons.access_time_outlined,
          size: 18,
          color: AppColors.textSecondary,
        ),
        border: const OutlineInputBorder(),
      ),
      child: Text(
        value.isEmpty ? 'Select time' : formatTime12Hour(value),
        style: AppTypography.bodyMedium.copyWith(
          color: value.isEmpty
              ? AppColors.textSecondary
              : AppColors.textPrimary,
        ),
      ),
    ),
  );
}
