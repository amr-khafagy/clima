import 'dart:async';

import 'package:clima/src/state/weather_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../state/weather_cubit.dart';

const _ink = Color(0xFF152343);
const _muted = Color(0xFF5E6B80);
const _blue = Color(0xFF365FC9);
const _canvas = Color(0xFFF4F7FC);

class CitySearchSheet extends StatefulWidget {
  const CitySearchSheet({super.key});

  @override
  State<CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<CitySearchSheet> {
  final _field = TextEditingController();
  Timer? _debounce;
  late final WeatherCubit _cubit;
  WeatherCubit get c => _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<WeatherCubit>();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cubit.cancelSearch();
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<WeatherCubit, WeatherState>(
    builder: (context, _) {
      final media = MediaQuery.of(context);
      final keyboardHeight = media.viewInsets.bottom;
      final availableHeight =
          (media.size.height - keyboardHeight - media.padding.top).clamp(
            0.0,
            media.size.height,
          );
      final sheetHeight = availableHeight * (keyboardHeight > 0 ? .96 : .78);

      return Padding(
        padding: EdgeInsets.only(bottom: keyboardHeight),
        child: Container(
          height: sheetHeight,
          padding: const EdgeInsets.fromLTRB(22, 13, 22, 20),
          decoration: const BoxDecoration(
            color: _canvas,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9DFE9),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              SizedBox(height: keyboardHeight > 0 ? 10 : 20),
              Semantics(
                header: true,
                child: const Text(
                  'Find a city',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (keyboardHeight == 0) ...[
                const SizedBox(height: 4),
                const Text(
                  'Search the world by city name',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 8),
              TextField(
                controller: _field,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (value) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 450),
                    () => c.search(value),
                  );
                },
                decoration: InputDecoration(
                  labelText: 'Search city',
                  hintText: 'Try Tokyo, London, CairoÃ¢â‚¬Â¦',
                  prefixIcon: const Icon(Icons.search_rounded, color: _muted),
                  suffixIcon: c.searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (c.searchError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Center(
                    child: Text(
                      c.searchError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _muted),
                    ),
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  itemCount: c.searchResults.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 56),
                  itemBuilder: (context, index) {
                    final city = c.searchResults[index];
                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 3,
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF0FF),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const ExcludeSemantics(
                            child: Icon(
                              Icons.location_on_outlined,
                              color: _blue,
                              size: 20,
                            ),
                          ),
                        ),
                        title: Text(
                          city.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          [city.admin1, city.country]
                              .where(
                                (value) => value != null && value.isNotEmpty,
                              )
                              .join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 11),
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: _muted,
                        ),
                        onTap: () async {
                          Navigator.pop(context);
                          await c.selectCity(city);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
