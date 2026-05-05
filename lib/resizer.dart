import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image/image.dart' as img;

import 'package:quickresize/components/SizeSelector.dart';
import 'package:quickresize/components/aspectRatioSelector.dart';
import 'package:quickresize/components/hwtTopView.dart';
import 'package:quickresize/provider/model.dart';
import 'package:quickresize/styles/colors.dart';

/// SAFELY load image dimensions
Future<ui.Image> getWidthHeight({required String path}) async {
  try {
    final file = File(path);

    if (!await file.exists()) {
      throw Exception('File does not exist');
    }

    final Uint8List bytes = await file.readAsBytes();
    final ui.Image decodedImage = await decodeImageFromList(bytes);

    return decodedImage;
  } catch (_) {
    throw Exception('Invalid or corrupted image file');
  }
}

class ResizePanel extends StatefulWidget {
  final FilePickerResult image;
  const ResizePanel({super.key, required this.image});

  @override
  State<ResizePanel> createState() => _ResizePanelState();
}

class _ResizePanelState extends State<ResizePanel> {
  @override
  Widget build(BuildContext context) {
    final stateProvider = Provider.of<StateProvider>(context);
    final imagePath = widget.image.files.first.path!;

    return FutureBuilder<ui.Image>(
      future: getWidthHeight(path: imagePath),
      builder: (context, snapshot) {
        // LOADING
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        // ERROR (corrupted image, unsupported format, etc.)
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.backgroud,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.broken_image,
                      size: 72, color: Colors.redAccent),
                  const SizedBox(height: 16),
                  Text(
                    'Failed to load image',
                    style: TextStyle(
                      color: AppColors.defaultText,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The selected image is corrupted or unsupported.',
                    style: TextStyle(color: AppColors.defaultText),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Go Back',
                      style: TextStyle(color: AppColors.backgroud),
                    ),
                  )
                ],
              ),
            ),
          );
        }

        // SUCCESS
        final decodedImage = snapshot.data!;

        stateProvider.setPhoto(
          path: imagePath,
          originalHeight: decodedImage.height,
          originalWidth: decodedImage.width,
          targetHeight: 0,
          targetWidth: 0,
        );

        return Scaffold(
          backgroundColor: AppColors.backgroud,
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  flex: 1,
                  child: Image.file(
                    File(imagePath),
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                HWTopView(),
                AspectRatioSelector(),
                SizedBox(height: MediaQuery.sizeOf(context).height * 0.03),
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.06,
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.nextButton,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    onPressed: () {
                      // VALIDATION
                      if (stateProvider.img.targetHeight == 0 ||
                          stateProvider.img.targetWidth == 0) {
                        _showError(
                          context,
                          'Height and Width cannot be 0',
                        );
                        return;
                      }

                      if (stateProvider.img.targetHeight >= 4000 ||
                          stateProvider.img.targetWidth >= 4000) {
                        _showError(
                          context,
                          'Height and Width cannot exceed 4K resolution (4000px)',
                        );
                        return;
                      }

                      // SAFE RESIZE
                      try {
                        final bytes =
                            File(stateProvider.img.path).readAsBytesSync();
                        final image = img.decodeImage(bytes);

                        if (image == null) {
                          throw Exception('Unsupported image format');
                        }

                        stateProvider.img.resizedImg = img.copyResize(
                          image,
                          width: stateProvider.img.targetWidth,
                          height: stateProvider.img.targetHeight,
                        );

                        stateProvider.uiState = "BS";

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SizeSelector(
                              imagge: stateProvider.img.resizedImg,
                            ),
                          ),
                        );
                      } catch (_) {
                        _showError(
                          context,
                          'Failed to process image. The file may be corrupted.',
                        );
                      }
                    },
                    child: Text(
                      "Next",
                      style: TextStyle(
                        color: AppColors.defaultText,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showError(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.backgroud,
        title: Text(
          'Error',
          style: TextStyle(color: AppColors.defaultText),
        ),
        content: Text(
          message,
          style: TextStyle(color: AppColors.defaultText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'OK',
              style: TextStyle(color: AppColors.defaultText),
            ),
          ),
        ],
      ),
    );
  }
}
