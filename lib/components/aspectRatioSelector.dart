import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:quickresize/provider/model.dart';
import 'package:quickresize/styles/colors.dart';
import 'package:quickresize/styles/styles.dart';

class AspectRatioSelector extends StatefulWidget {
  const AspectRatioSelector({super.key});

  @override
  State<AspectRatioSelector> createState() => _AspectRatioSelectorState();
}

class _AspectRatioSelectorState extends State<AspectRatioSelector> {
  TextEditingController heightController = TextEditingController();
  TextEditingController widthController = TextEditingController();

  @override
  void initState() {
    super.initState();
    heightController = TextEditingController();
    widthController = TextEditingController();
  }

  @override
  void dispose() {
    heightController.dispose();
    widthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = Provider.of<StateProvider>(context);

    return GestureDetector(
      onTap: () {},
      child: Container(
        color: AppColors.backgroud,
        child: Padding(
          padding: EdgeInsets.only(
            left: MediaQuery.sizeOf(context).width * 0.08,
            right: MediaQuery.sizeOf(context).width * 0.1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.02,
              ),

              /// HEIGHT INPUT
              TextField(
                decoration: textfieldStyle(hintText: "Height"),
                style: TextStyle(color: AppColors.defaultText),
                keyboardType: TextInputType.number,
                controller: heightController,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) {
                  if (value.isNotEmpty) {
                    stateProvider.img.targetHeight = int.parse(value);
                  } else {
                    stateProvider.img.targetHeight = 0;
                  }
                },
              ),

              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.02,
              ),

              /// WIDTH INPUT
              TextField(
                decoration: textfieldStyle(hintText: "Width"),
                style: TextStyle(color: AppColors.defaultText),
                keyboardType: TextInputType.number,
                controller: widthController,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) {
                  if (value.isNotEmpty) {
                    stateProvider.img.targetWidth = int.parse(value);
                  } else {
                    stateProvider.img.targetWidth = 0;
                  }
                },
              ),

              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.03,
              ),

              /// SINGLE BUTTON (REPLACES SEGMENTED BUTTON)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonBackground,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    final originalHeight = stateProvider.img.originalHeight;
                    final originalWidth = stateProvider.img.originalWidth;

                    heightController.text = '$originalHeight';
                    widthController.text = '$originalWidth';

                    stateProvider.img.targetHeight = originalHeight;
                    stateProvider.img.targetWidth = originalWidth;
                  },
                  child: const Text("Use Original Size"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
