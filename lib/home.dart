import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:quickresize/components/dottedBackground.dart';
import 'package:quickresize/provider/model.dart';
import 'package:quickresize/styles/colors.dart';

Future<({Uint8List compressed, int outputSizeKB})> _processImageInIsolate(
  ({String path, int width, int height, int maxSizeKB}) params,
) async {
  final bytes = await File(params.path).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw Exception('Could not decode image');
  }

  final resized = img.copyResize(
    decoded,
    width: params.width,
    height: params.height,
  );

  Uint8List compressed = img.encodeJpg(resized, quality: 100);
  if ((compressed.length / 1024).round() <= params.maxSizeKB) {
    return (
      compressed: compressed,
      outputSizeKB: (compressed.length / 1024).round(),
    );
  }

  int low = 10;
  int high = 99;
  Uint8List bestCompressed = img.encodeJpg(resized, quality: low);
  int bestSizeKB = (bestCompressed.length / 1024).round();

  if (bestSizeKB > params.maxSizeKB) {
    return (compressed: bestCompressed, outputSizeKB: bestSizeKB);
  }

  while (low <= high) {
    final mid = (low + high) ~/ 2;
    final candidate = img.encodeJpg(resized, quality: mid);
    final candidateKB = (candidate.length / 1024).round();
    if (candidateKB <= params.maxSizeKB) {
      bestCompressed = candidate;
      bestSizeKB = candidateKB;
      low = mid + 1;
    } else {
      high = mid - 1;
    }
  }

  return (
    compressed: bestCompressed,
    outputSizeKB: bestSizeKB,
  );
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final TextEditingController _widthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _sizeController = TextEditingController(text: '30');

  String _sizeUnit = 'KB';
  FilePickerResult? _selectedFile;
  bool _isProcessing = false;
  OverlayEntry? _snackBarEntry;
  bool get _hasImage => _selectedFile?.files.single.path != null;

  @override
  void dispose() {
    _snackBarEntry?.remove();
    _snackBarEntry = null;
    _widthController.dispose();
    _heightController.dispose();
    _sizeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.single.path != null && mounted) {
      final path = result.files.single.path!;
      final bytes = await File(path).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded != null && mounted) {
        final state = Provider.of<StateProvider>(context, listen: false);
        _widthController.text = decoded.width.toString();
        _heightController.text = decoded.height.toString();
        state.setPhoto(
          path: path,
          originalHeight: decoded.height,
          originalWidth: decoded.width,
          targetHeight: decoded.height,
          targetWidth: decoded.width,
        );
        setState(() {
          _selectedFile = result;
        });
      }
    }
  }

  void _setDefaultSize() {
    if (!_hasImage) return;
    final state = Provider.of<StateProvider>(context, listen: false);
    final defaultW = state.img.originalWidth;
    final defaultH = state.img.originalHeight;
    _widthController.text = defaultW.toString();
    _heightController.text = defaultH.toString();
    state.img.targetWidth = defaultW;
    state.img.targetHeight = defaultH;
  }

  Future<void> _setDefaultFileSize() async {
    if (!_hasImage) return;
    final path = _selectedFile!.files.single.path!;
    final byteLength = await File(path).length();
    final sizeInKB = (byteLength / 1024).round().clamp(1, 999999);
    if (mounted) {
      setState(() {
        _sizeController.text = sizeInKB.toString();
        _sizeUnit = 'KB';
      });
    }
  }

  void _hideCustomSnackBar() {
    _snackBarEntry?.remove();
    _snackBarEntry = null;
  }

  void _showCustomSnackBar({
    required String title,
    String? subtitle,
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _hideCustomSnackBar();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: MediaQuery.paddingOf(overlayContext).top + 10,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.buttonBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.border,
                  offset: Offset(3, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13.5),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      color: isError ? Colors.redAccent : AppColors.primaryColor,
                    ),
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isError
                              ? Colors.redAccent.withValues(alpha: 0.2)
                              : AppColors.primaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isError ? Icons.error_outline : Icons.check,
                          color: AppColors.defaultText,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.fredoka(
                                color: AppColors.defaultText,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (subtitle != null)
                              Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.fredoka(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (actionLabel != null && onAction != null) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          _hideCustomSnackBar();
                          onAction();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border, width: 1.8),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.border,
                                offset: Offset(2, 2),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Text(
                            actionLabel,
                            style: GoogleFonts.fredoka(
                              color: AppColors.defaultText,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                    IconButton(
                      onPressed: _hideCustomSnackBar,
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.defaultText,
                        size: 20,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    _snackBarEntry = entry;
    Overlay.of(context).insert(entry);
    Future.delayed(const Duration(seconds: 4), () {
      if (_snackBarEntry == entry) {
        _hideCustomSnackBar();
      }
    });
  }

  Future<void> _resizeAndSave() async {
    if (_selectedFile == null || _selectedFile!.files.single.path == null) {
      _showCustomSnackBar(
        title: 'No Image Selected',
        subtitle: 'Please select an image first.',
        isError: true,
      );
      return;
    }

    final width = int.tryParse(_widthController.text) ?? 0;
    final height = int.tryParse(_heightController.text) ?? 0;
    final rawSize = int.tryParse(_sizeController.text) ?? 0;
    final maxSizeKB = _sizeUnit == 'MB' ? rawSize * 1024 : rawSize;

    if (width <= 0 || height <= 0) {
      _showCustomSnackBar(
        title: 'Invalid Dimensions',
        subtitle: 'Height and Width cannot be 0.',
        isError: true,
      );
      return;
    }

    if (width >= 5000 || height >= 5000) {
      _showCustomSnackBar(
        title: 'Resolution Too Large',
        subtitle: 'Height and Width cannot exceed 5K resolution (5000px).',
        isError: true,
      );
      return;
    }

    if (maxSizeKB <= 0) {
      _showCustomSnackBar(
        title: 'Invalid Target Size',
        subtitle: 'Target File Size must be greater than 0.',
        isError: true,
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final state = Provider.of<StateProvider>(context, listen: false);
      final imagePath = state.img.path;

      final result = await compute(_processImageInIsolate, (
        path: imagePath,
        width: width,
        height: height,
        maxSizeKB: maxSizeKB,
      ));

      state.img.targetWidth = width;
      state.img.targetHeight = height;
      state.img.sizeInKB = maxSizeKB;

      final outputSizeKB = result.outputSizeKB;
      if (outputSizeKB > maxSizeKB) {
        if (mounted) {
          _showCustomSnackBar(
            title: 'Cannot be lower than $outputSizeKB KB',
            subtitle: 'Try a larger target size or smaller dimensions.',
            isError: true,
          );
        }
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final outPath = '${tempDir.path}/quickresize_output.jpg';
      await File(outPath).writeAsBytes(result.compressed);
      await Gal.putImage(outPath);

      if (mounted) {
        _showCustomSnackBar(
          title: 'Resize Complete!',
          subtitle: '$outputSizeKB KB • Ready offline',
       
          onAction: () => Gal.putImage(outPath),
        );
      }
    } catch (e, st) {
      debugPrint('Resize error: $e\n$st');
      if (mounted) {
        _showCustomSnackBar(
          title: 'Resize Failed',
          subtitle: '$e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = Provider.of<StateProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.backgroud,
      body: DottedBackground(
        backgroundColor: AppColors.backgroud,
        dotColor: AppColors.dotColor,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                Expanded(
                  child: _NeoBrutalistCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _buildImageSelectorSection()),
                        const Divider(
                          color: AppColors.dotColor,
                          thickness: 1.5,
                          height: 20,
                        ),
                        _buildDimensionSettingsSection(stateProvider),
                        const Divider(
                          color: AppColors.dotColor,
                          thickness: 1.5,
                          height: 20,
                        ),
                        _buildTargetFileSizeSection(),
                        const SizedBox(height: 16),
                        _buildResizeButton(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        
      ],
    );
  }

  Widget _buildImageSelectorSection() {
    final imagePath = _selectedFile?.files.single.path;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        
          const SizedBox(height: 12),
          Expanded(
            child: GestureDetector(
              onTap: _pickImage,
            child: CustomPaint(
              painter: _DashedBorderPainter(
                color: AppColors.border,
                strokeWidth: 2,
                radius: 16,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                   
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: imagePath != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  File(imagePath),
                                  fit: BoxFit.contain,
                                ),
                              )
                            : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 8),
                                const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 56,
                                  color: AppColors.defaultText,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Tap to upload image',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.fredoka(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.defaultText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Works entirely offline. Your data\nnever leaves your device.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.fredoka(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.defaultText,
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),
        ],
    );
  }

  Widget _buildDimensionSettingsSection(StateProvider stateProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
          Text(
            'Dimension Settings',
            style: GoogleFonts.fredoka(
              color: AppColors.defaultText,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _PxInputField(
                  controller: _widthController,
                  hint: 'Width',
                  onChanged: (v) {
                    if (_hasImage) {
                      stateProvider.img.targetWidth = int.tryParse(v) ?? 0;
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PxInputField(
                  controller: _heightController,
                  hint: 'Height',
                  onChanged: (v) {
                    if (_hasImage) {
                      stateProvider.img.targetHeight = int.tryParse(v) ?? 0;
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _hasImage ? _setDefaultSize : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: AppColors.defaultText,
                disabledBackgroundColor: AppColors.inputSuffix,
                disabledForegroundColor: Colors.grey.shade600,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: _hasImage ? AppColors.border : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Set Default Size',
                    style: GoogleFonts.fredoka(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.refresh, size: 20),
                ],
              ),
            ),
          ),
        ],
    );
  }

  Widget _buildTargetFileSizeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Target File Size',
                style: GoogleFonts.fredoka(
                  color: AppColors.defaultText,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              FilledButton(
                onPressed: _hasImage ? _setDefaultFileSize : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: AppColors.defaultText,
                  disabledBackgroundColor: AppColors.inputSuffix,
                  disabledForegroundColor: Colors.grey.shade600,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: _hasImage ? AppColors.border : Colors.grey.shade400,
                      width: 1.8,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Set Default',
                      style: GoogleFonts.fredoka(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.refresh, size: 14),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.buttonBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 2),
                  ),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: TextField(
                    controller: _sizeController,
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.fredoka(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.defaultText,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                height: 48,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.inputSuffix,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border, width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ['KB', 'MB'].map((unit) {
                    final selected = _sizeUnit == unit;
                    return GestureDetector(
                      onTap: () => setState(() => _sizeUnit = unit),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: selected
                              ? Border.all(color: AppColors.border, width: 1.8)
                              : null,
                        ),
                        child: Text(
                          unit,
                          style: GoogleFonts.fredoka(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.defaultText,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
    );
  }

  Widget _buildResizeButton() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: AppColors.border,
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: FilledButton(
        onPressed: _isProcessing ? null : _resizeAndSave,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: AppColors.defaultText,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.border, width: 2.5),
          ),
        ),
        child: _isProcessing
            ? const SizedBox(
                height: 26,
                width: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.defaultText,
                ),
              )
            : Text(
                'Resize Image',
                style: GoogleFonts.fredoka(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.defaultText,
                ),
              ),
      ),
    );
  }
}

class _NeoBrutalistCard extends StatelessWidget {
  final Widget child;
  const _NeoBrutalistCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.buttonBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.border,
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _PxInputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const _PxInputField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.buttonBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                onChanged: onChanged,
                style: GoogleFonts.fredoka(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.defaultText,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: GoogleFonts.fredoka(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.defaultText,
                  ),
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          Container(
            width: 40,
            height: double.infinity,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.inputSuffix,
              borderRadius: BorderRadius.horizontal(right: Radius.circular(10)),
            ),
            child: Text(
              'px',
              style: GoogleFonts.fredoka(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.defaultText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;

  _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 8.0;
    const dashSpace = 6.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) => false;
}

