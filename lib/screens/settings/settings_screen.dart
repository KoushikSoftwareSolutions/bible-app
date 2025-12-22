import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../theme/theme_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeController theme = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
      ),
      body: Obx(() {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            DropdownButtonFormField<ThemeMode>(
              initialValue:
                  theme.isDarkMode.value ? ThemeMode.dark : ThemeMode.light,
              decoration: const InputDecoration(
                labelText: 'Theme Mode',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text('System')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
              onChanged: (m) {
                if (m != null) theme.toggleTheme();
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('High Contrast'),
              value: theme.highContrast.value,
              onChanged: (_) =>
                  theme.highContrast.value = !theme.highContrast.value,
            ),
            const SizedBox(height: 12),
            Text('Text Size', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            DropdownButtonFormField<double>(
              initialValue: theme.textScale.value,
              decoration: const InputDecoration(
                labelText: 'Font Scale',
                border: OutlineInputBorder(),
              ),
              items: [1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2.0]
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text('${s.toStringAsFixed(1)}x'),
                      ))
                  .toList(),
              onChanged: (s) {
                if (s != null) theme.textScale.value = s;
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Reduce Motion'),
              value: theme.reduceMotion.value,
              onChanged: (v) => theme.reduceMotion.value = v,
            ),
            const SizedBox(height: 12),
            Text('Typography', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: theme.fontFamily.value.isEmpty
                  ? null
                  : theme.fontFamily.value,
              decoration: const InputDecoration(
                labelText: 'Font Family',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: '', child: Text('System Default')),
                DropdownMenuItem(
                    value: 'Merriweather', child: Text('Merriweather')),
                DropdownMenuItem(value: 'Roboto', child: Text('Roboto')),
              ],
              onChanged: (f) {
                theme.fontFamily.value = f ?? '';
              },
            ),
          ],
        );
      }),
    );
  }
}
