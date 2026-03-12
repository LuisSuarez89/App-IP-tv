import 'package:flutter/material.dart';

class CategorySelector extends StatefulWidget {
  const CategorySelector({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  @override
  State<CategorySelector> createState() => _CategorySelectorState();
}

class _CategorySelectorState extends State<CategorySelector> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.selectedCategory);
  }

  @override
  void didUpdateWidget(CategorySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedCategory != oldWidget.selectedCategory) {
      if (_controller.text != widget.selectedCategory) {
        _controller.text = widget.selectedCategory;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return DropdownMenu<String>(
            controller: _controller,
            width: constraints.maxWidth,
            initialSelection: widget.selectedCategory,
            enableFilter: true, // Habilita el filtrado al escribir
            enableSearch: true, // Habilita buscar en las opciones
            menuHeight: 300, // Limita la altura del menú para que no ocupe toda la pantalla
            label: const Text('Buscar categoría'),
            leadingIcon: const Icon(Icons.search),
            inputDecorationTheme: InputDecorationTheme(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            dropdownMenuEntries: widget.categories.map((category) {
              return DropdownMenuEntry<String>(
                value: category,
                label: category,
              );
            }).toList(),
            onSelected: (value) {
              if (value != null) {
                widget.onCategorySelected(value);
                // Asegurarnos de que pierda el foco para ocultar el teclado
                FocusScope.of(context).unfocus();
              }
            },
          );
        },
      ),
    );
  }
}
