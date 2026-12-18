import 'package:vendo/shared/widgets/quiero_section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/data/public_barcode_catalog.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/sales/presentation/quick_sale_sheets.dart';
import 'package:vendo/features/sales/presentation/sales_controller.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({
    super.key,
    this.productId,
    this.initialBarcode,
  });

  final String? productId;
  final String? initialBarcode;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _salePriceCtrl = TextEditingController();
  final _costPriceCtrl = TextEditingController();
  final _initialStockCtrl = TextEditingController(text: '0');
  final _minStockCtrl = TextEditingController();

  String _unit = 'pieza';
  int _scale = 1;
  String? _categoryId;
  bool _isQuickSale = false;
  String? _quickSectionId;
  bool _isFavorite = false;
  bool _isSaving = false;
  bool _isLoaded = false;
  ProductEntity? _editingProduct;
  String? _errorMessage;
  String? _lookupMessage;
  String? _suggestedName;
  String? _suggestedSku;
  bool _isLookingUp = false;
  int _lookupRequest = 0;

  bool get _isEditing => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      Future.microtask(_loadProduct);
    } else {
      _barcodeCtrl.text = widget.initialBarcode?.trim() ?? '';
      _suggestSkuFromBarcode();
      _isLoaded = true;
      if (PublicBarcodeCatalog.supports(_barcodeCtrl.text.trim())) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _lookupBarcode();
        });
      }
    }
  }

  void _suggestSkuFromBarcode() {
    final currentSku = _skuCtrl.text;
    if (currentSku.trim().isNotEmpty && currentSku != _suggestedSku) return;

    final barcode = _barcodeCtrl.text.trim();
    _skuCtrl.text = barcode;
    _suggestedSku = barcode.isEmpty ? null : barcode;
  }

  Future<void> _fillRandomSku() async {
    final name = _nameCtrl.text.trim();
    if (_isEditing || _isSaving || name.isEmpty) return;

    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;

    var candidate = generateRandomSkuFromName(name);
    if (session != null && store != null) {
      final catalogRepo = ref.read(catalogRepositoryProvider);
      for (var attempt = 0; attempt < 5; attempt++) {
        final existing = await catalogRepo.findByBarcodeOrSku(
          companyId: session.company.id,
          storeId: store.id,
          code: candidate,
          includeInactive: true,
        );
        if (existing == null) break;
        candidate = generateRandomSkuFromName(name);
      }
    }
    if (!mounted) return;
    _skuCtrl.text = candidate;
    _suggestedSku = null;
  }

  void _barcodeChanged() {
    if (_isEditing) return;
    setState(() {
      _lookupRequest++;
      _isLookingUp = false;
      _lookupMessage = null;
      if (_nameCtrl.text == _suggestedName) _nameCtrl.clear();
      _suggestedName = null;
      _suggestSkuFromBarcode();
    });
  }

  Future<void> _lookupBarcode() async {
    if (_isEditing || _isSaving || _isLookingUp) return;
    final code = _barcodeCtrl.text.trim();
    if (!PublicBarcodeCatalog.supports(code)) {
      setState(() => _lookupMessage =
          'Ingresa un código comercial de 8, 12, 13 o 14 dígitos, o continúa manualmente.');
      return;
    }
    final request = ++_lookupRequest;
    setState(() {
      _isLookingUp = true;
      _lookupMessage = null;
    });
    try {
      final match = await const PublicBarcodeCatalog().lookup(code);
      if (!mounted || request != _lookupRequest || _isSaving) return;
      setState(() {
        if (match == null) {
          _lookupMessage =
              'El código no aparece en el catálogo público. Completa el formulario manualmente.';
          return;
        }
        final suggestedName = match.suggestedName;
        if (suggestedName != null && _nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = suggestedName.length <= 160
              ? suggestedName
              : suggestedName.substring(0, 160).trimRight();
          _suggestedName = _nameCtrl.text;
        }
        final presentation = match.presentation;
        _lookupMessage = suggestedName == null
            ? 'Ficha de ${match.source} sin nombre. Escribe el nombre manualmente.'
            : 'Encontrado en ${match.source}. Revisa el nombre y la presentación.';
        if (presentation != null) {
          _lookupMessage = '$_lookupMessage Contenido: $presentation.';
        }
      });
    } catch (_) {
      if (!mounted || request != _lookupRequest) return;
      setState(() => _lookupMessage =
          'No se pudo consultar el catálogo. Revisa la conexión o continúa manualmente.');
    } finally {
      if (mounted && request == _lookupRequest) {
        setState(() => _isLookingUp = false);
      }
    }
  }

  Future<void> _loadProduct() async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;

    final product = await ref.read(catalogRepositoryProvider).getProductById(
          companyId: session.company.id,
          storeId: store.id,
          productId: widget.productId!,
        );
    final prefs = product == null
        ? (isQuickSale: false, isFavorite: false, sectionId: null)
        : await ref.read(salesRepositoryProvider).getQuickSalePreferences(
              companyId: session.company.id,
              storeId: store.id,
              userId: session.user.id,
              productId: product.id,
            );
    if (product != null && mounted) {
      setState(() {
        _editingProduct = product;
        _isQuickSale = prefs.isQuickSale;
        _isFavorite = prefs.isFavorite;
        _quickSectionId = prefs.sectionId;
        _nameCtrl.text = product.name;
        _skuCtrl.text = product.sku;
        _barcodeCtrl.text = product.barcode ?? '';
        _unit = product.unit;
        _scale = product.quantityScale;
        _categoryId = product.categoryId;
        _salePriceCtrl.text =
            (product.salePriceCents / 100.0).toStringAsFixed(2);
        if (product.costPriceCents != null) {
          _costPriceCtrl.text =
              (product.costPriceCents! / 100.0).toStringAsFixed(2);
        }
        if (product.minStockQty != null) {
          _minStockCtrl.text = product.quantityScale > 1
              ? (product.minStockQty! / product.quantityScale)
                  .toStringAsFixed(3)
              : product.minStockQty.toString();
        }
        _isLoaded = true;
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _barcodeCtrl.dispose();
    _salePriceCtrl.dispose();
    _costPriceCtrl.dispose();
    _initialStockCtrl.dispose();
    _minStockCtrl.dispose();
    super.dispose();
  }

  void _onUnitChanged(String unit) {
    setState(() {
      _unit = unit;
      _scale = unit == 'kg' ? 1000 : 1;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;

    final salePriceCents = parseMxnToCents(_salePriceCtrl.text);
    if (salePriceCents == null) {
      setState(() => _errorMessage = 'Ingresa un precio de venta válido.');
      return;
    }

    final costCents = _costPriceCtrl.text.trim().isEmpty
        ? null
        : parseMxnToCents(_costPriceCtrl.text);
    if (_costPriceCtrl.text.trim().isNotEmpty && costCents == null) {
      setState(() => _errorMessage = 'Ingresa un costo válido.');
      return;
    }

    final minStock = _minStockCtrl.text.trim().isEmpty
        ? null
        : parseScaledQuantity(_minStockCtrl.text, _scale);
    if (_minStockCtrl.text.trim().isNotEmpty && minStock == null) {
      setState(() => _errorMessage = 'Ingresa una existencia mínima válida.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(catalogRepositoryProvider);
      final salesRepo = ref.read(salesRepositoryProvider);
      if (_isEditing) {
        await repo.updateProductOffline(
          companyId: session.company.id,
          storeId: store.id,
          productId: widget.productId!,
          categoryId: _categoryId,
          clearCategory: _categoryId == null,
          name: _nameCtrl.text,
          sku: _skuCtrl.text,
          barcode: _barcodeCtrl.text,
          unit: _unit,
          quantityScale: _scale,
          salePriceCents: salePriceCents,
          costPriceCents: costCents,
          minStockQty: minStock,
        );
        await salesRepo.saveQuickSalePreferences(
          companyId: session.company.id,
          storeId: store.id,
          userId: session.user.id,
          productId: widget.productId!,
          isQuickSale: _isQuickSale,
          isFavorite: _isFavorite,
          sectionId: _quickSectionId,
        );
      } else {
        final initialStock =
            parseScaledQuantity(_initialStockCtrl.text, _scale);
        if (initialStock == null) {
          setState(() {
            _isSaving = false;
            _errorMessage = 'Ingresa una cantidad inicial válida.';
          });
          return;
        }
        final createdId = await repo.createProductOffline(
          companyId: session.company.id,
          storeId: store.id,
          categoryId: _categoryId,
          name: _nameCtrl.text,
          sku: _skuCtrl.text,
          barcode: _barcodeCtrl.text,
          unit: _unit,
          quantityScale: _scale,
          salePriceCents: salePriceCents,
          costPriceCents: costCents,
          initialStockQty: initialStock,
          minStockQty: minStock,
        );
        if (_isQuickSale || _isFavorite || _quickSectionId != null) {
          await salesRepo.saveQuickSalePreferences(
            companyId: session.company.id,
            storeId: store.id,
            userId: session.user.id,
            productId: createdId,
            isQuickSale: _isQuickSale || _isFavorite || _quickSectionId != null,
            isFavorite: _isFavorite,
            sectionId: _quickSectionId,
          );
        }
      }
      if (mounted) context.pop();
    } catch (e) {
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _restock() async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null || !_isEditing) return;

    final repository = ref.read(catalogRepositoryProvider);
    final product = await repository.getProductById(
      companyId: session.company.id,
      storeId: store.id,
      productId: widget.productId!,
    );
    if (!mounted || product == null || !product.isActive) return;

    final added = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RestockDialog(
        product: product,
        onSave: (quantity) => repository.restockProductOffline(
          companyId: session.company.id,
          storeId: store.id,
          productId: product.id,
          quantity: quantity,
          quantityScale: product.quantityScale,
        ),
      ),
    );
    if (mounted && added == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Existencias actualizadas.')),
      );
    }
  }

  Future<void> _deactivate() async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null || !_isEditing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desactivar producto'),
        content: const Text(
          'El producto dejará de aparecer en nuevas ventas pero conservará su historial.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(catalogRepositoryProvider).deactivateProductOffline(
            companyId: session.company.id,
            storeId: store.id,
            productId: widget.productId!,
          );
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final store = session?.activeStore;
    final categories = ref.watch(storeCategoriesProvider).valueOrNull ?? [];
    final quickSections =
        ref.watch(quickSaleSectionsProvider).valueOrNull ?? [];
    final validQuickSectionId =
        quickSections.any((s) => s.id == _quickSectionId)
            ? _quickSectionId
            : null;

    return Scaffold(
      appBar: quieroSectionHeader(
        context,
        title: _isEditing ? 'Editar producto' : 'Nuevo producto',
        actions: [
          if (_isEditing && (_editingProduct?.isActive ?? false))
            IconButton(
              tooltip: 'Desactivar producto',
              icon: const Icon(Icons.archive_outlined),
              onPressed: _deactivate,
            ),
        ],
      ),
      body: !_isLoaded
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                VendoSpacing.lg,
                VendoSpacing.lg,
                VendoSpacing.lg,
                VendoSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_editingProduct?.isActive == true) ...[
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _restock,
                        icon: const Icon(Icons.add_box_outlined),
                        label: const Text('Agregar existencias'),
                      ),
                      const SizedBox(height: VendoSpacing.md),
                    ],
                    _ProductSection(
                      title: 'Información básica',
                      icon: Icons.inventory_2_outlined,
                      children: [
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nombre *',
                            prefixIcon: Icon(Icons.text_fields),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'El nombre es obligatorio.'
                              : null,
                        ),
                        const SizedBox(height: VendoSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _skuCtrl,
                                onChanged: (_) => _suggestedSku = null,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  labelText: 'Código interno (SKU) *',
                                  prefixIcon: Icon(Icons.tag),
                                  hintText: 'ej. MZ-100',
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'El código interno es obligatorio.'
                                        : null,
                              ),
                            ),
                            if (!_isEditing) ...[
                              const SizedBox(width: VendoSpacing.sm),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _nameCtrl,
                                builder: (context, nameValue, _) {
                                  final canGenerate = !_isSaving &&
                                      nameValue.text.trim().isNotEmpty;
                                  return Tooltip(
                                    message: canGenerate
                                        ? 'Generar SKU automático'
                                        : 'Escribe un nombre para generar SKU',
                                    child: SizedBox(
                                      height: 52,
                                      width: 52,
                                      child: IconButton.filledTonal(
                                        key: const Key('generate-sku-button'),
                                        onPressed:
                                            canGenerate ? _fillRandomSku : null,
                                        style: IconButton.styleFrom(
                                          backgroundColor: canGenerate
                                              ? VendoColors.primary
                                                  .withValues(alpha: .12)
                                              : VendoColors.surfaceMuted,
                                          foregroundColor: canGenerate
                                              ? VendoColors.primary
                                              : VendoColors.textSecondary,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        icon: const Icon(
                                            Icons.auto_awesome_outlined),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: VendoSpacing.md),
                        TextFormField(
                          controller: _barcodeCtrl,
                          onChanged: (_) => _barcodeChanged(),
                          onFieldSubmitted: (_) => _lookupBarcode(),
                          textInputAction:
                              _isEditing ? null : TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: 'Código de barras (opcional)',
                            hintText: 'ej. 7501055300001',
                            suffixIcon: IconButton(
                              tooltip: 'Escanear código de barras',
                              icon: const Icon(Icons.qr_code_scanner),
                              onPressed: () async {
                                final scanned =
                                    await context.push<String>('/scanner');
                                if (scanned != null && mounted) {
                                  if (_barcodeCtrl.text.trim() !=
                                      scanned.trim()) {
                                    _barcodeCtrl.text = scanned.trim();
                                    _barcodeChanged();
                                  }
                                  if (!_isEditing &&
                                      PublicBarcodeCatalog.supports(
                                          scanned.trim())) {
                                    await _lookupBarcode();
                                  }
                                }
                              },
                            ),
                          ),
                        ),
                        if (!_isEditing) ...[
                          TextButton.icon(
                            onPressed: _isLookingUp || _isSaving
                                ? null
                                : _lookupBarcode,
                            icon: const Icon(Icons.search),
                            label: Text(_isLookingUp
                                ? 'Buscando…'
                                : 'Buscar por código'),
                          ),
                          if (_lookupMessage != null)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                _lookupMessage!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ],
                    ),
                    const SizedBox(height: VendoSpacing.md),
                    _ProductSection(
                      title: 'Clasificación',
                      icon: Icons.sell_outlined,
                      children: [
                        _ProductFieldPair(
                          first: DropdownButtonFormField<String?>(
                            isExpanded: true,
                            initialValue: _categoryId,
                            decoration:
                                const InputDecoration(labelText: 'Categoría'),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Sin categoría'),
                              ),
                              ...categories.map(
                                (c) => DropdownMenuItem<String?>(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                              ),
                            ],
                            onChanged: (v) => setState(() => _categoryId = v),
                          ),
                          second: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _unit,
                            decoration: const InputDecoration(
                                labelText: 'Unidad de venta'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'pieza', child: Text('Pieza')),
                              DropdownMenuItem(
                                  value: 'bulto', child: Text('Bulto')),
                              DropdownMenuItem(
                                  value: 'kg', child: Text('Kilogramo (kg)')),
                            ],
                            onChanged: (v) {
                              if (v != null) _onUnitChanged(v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: VendoSpacing.md),
                    _ProductSection(
                      title: 'Venta rápida',
                      icon: Icons.flash_on_outlined,
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Configurar como venta rápida'),
                          subtitle: const Text(
                            'Habilita este producto en el acceso rápido al cobrar.',
                          ),
                          value: _isQuickSale,
                          onChanged: _isSaving
                              ? null
                              : (v) => setState(() {
                                    _isQuickSale = v;
                                    if (!v) {
                                      _isFavorite = false;
                                      _quickSectionId = null;
                                    }
                                  }),
                        ),
                        if (_isQuickSale) ...[
                          const SizedBox(height: VendoSpacing.sm),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String?>(
                                  key: ValueKey(
                                    'quick_section_${validQuickSectionId ?? 'none'}',
                                  ),
                                  isExpanded: true,
                                  initialValue: validQuickSectionId,
                                  decoration: const InputDecoration(
                                    labelText: 'Sección de venta rápida',
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Sin sección'),
                                    ),
                                    ...quickSections.map(
                                      (s) => DropdownMenuItem<String?>(
                                        value: s.id,
                                        child: Text(s.displayLabel),
                                      ),
                                    ),
                                  ],
                                  onChanged: _isSaving
                                      ? null
                                      : (v) =>
                                          setState(() => _quickSectionId = v),
                                ),
                              ),
                              if (session != null && store != null) ...[
                                const SizedBox(width: VendoSpacing.sm),
                                TextButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : () async {
                                          final created =
                                              await showCreateQuickSaleSectionDialog(
                                            context,
                                            ref,
                                          );
                                          if (created != null && mounted) {
                                            setState(
                                              () =>
                                                  _quickSectionId = created.id,
                                            );
                                          }
                                        },
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Nueva'),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: VendoSpacing.xs),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Favorito en Venta rápida'),
                            subtitle: const Text(
                              'Aparece en Favoritos y se ordena según se aplique en ventas.',
                            ),
                            value: _isFavorite,
                            onChanged: _isSaving
                                ? null
                                : (v) => setState(() => _isFavorite = v),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: VendoSpacing.md),
                    _ProductSection(
                      title: 'Precios e inventario',
                      icon: Icons.payments_outlined,
                      children: [
                        _ProductFieldPair(
                          first: TextFormField(
                            controller: _salePriceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Precio de venta (MXN) *',
                              prefixText: r'$ ',
                            ),
                          ),
                          second: TextFormField(
                            controller: _costPriceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Costo de compra (MXN, opcional)',
                              prefixText: r'$ ',
                            ),
                          ),
                        ),
                        if (!_isEditing) ...[
                          const SizedBox(height: VendoSpacing.md),
                          TextFormField(
                            controller: _initialStockCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Existencia inicial ($_unit)',
                            ),
                          ),
                        ],
                        const SizedBox(height: VendoSpacing.md),
                        TextFormField(
                          controller: _minStockCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText:
                                'Alerta de existencias ($_unit, opcional)',
                            prefixIcon: const Icon(Icons.inventory_2_outlined),
                          ),
                        ),
                      ],
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: VendoSpacing.md),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: VendoColors.error),
                      ),
                    ],
                    const SizedBox(height: VendoSpacing.xl),
                    FilledButton.icon(
                      onPressed: _isSaving ? null : _save,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        _isEditing ? 'Guardar cambios' : 'Guardar producto',
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _RestockDialog extends StatefulWidget {
  const _RestockDialog({required this.product, required this.onSave});

  final ProductEntity product;
  final Future<void> Function(int quantity) onSave;

  @override
  State<_RestockDialog> createState() => _RestockDialogState();
}

class _RestockDialogState extends State<_RestockDialog> {
  String _quantity = '';
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    final input = _quantity.trim().replaceAll(',', '.');
    final scale = widget.product.quantityScale;
    final quantity = input.length > 14 || (scale == 1 && input.contains('.'))
        ? null
        : parseScaledQuantity(input, scale);
    if (quantity == null || quantity <= 0) {
      setState(() => _error = scale > 1
          ? 'Ingresa una cantidad positiva con hasta 3 decimales.'
          : 'Ingresa una cantidad entera mayor que cero.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(quantity);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is CatalogValidationException
            ? error.toString()
            : 'No se pudo guardar la entrada. Inténtalo de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final stock = formatScaledQuantity(
      product.stockQty,
      product.quantityScale,
      product.unit,
    );
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Agregar existencias'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(product.name),
            Text('Existencias actuales: $stock'),
            const SizedBox(height: VendoSpacing.md),
            TextField(
              autofocus: true,
              readOnly: _saving,
              keyboardType: TextInputType.numberWithOptions(
                decimal: product.quantityScale > 1,
              ),
              textInputAction: TextInputAction.done,
              onChanged: (value) => _quantity = value,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: 'Cantidad a agregar (${product.unit})',
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Guardando…' : 'Agregar'),
          ),
        ],
      ),
    );
  }
}

class _ProductSection extends StatelessWidget {
  const _ProductSection(
      {required this.title, required this.icon, required this.children});

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: VendoColors.surfaceMuted,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Icon(icon, color: VendoColors.primary),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children),
            ),
          ],
        ),
      );
}

class _ProductFieldPair extends StatelessWidget {
  const _ProductFieldPair({required this.first, required this.second});
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final scaledWidth = MediaQuery.textScalerOf(context).scale(350);
          if (constraints.maxWidth < scaledWidth) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  first,
                  const SizedBox(height: 12),
                  second,
                ]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ]);
        },
      );
}
