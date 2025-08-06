import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController cameraController = MobileScannerController(
    formats: [BarcodeFormat.qrCode],
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  bool _isPermissionGranted = false;
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasScanned = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final status = await Permission.camera.status;
    
    if (status.isDenied) {
      final result = await Permission.camera.request();
      setState(() {
        _isPermissionGranted = result.isGranted;
        _isLoading = false;
        if (!result.isGranted) {
          _errorMessage = 'Kamera-Berechtigung erforderlich zum Scannen von QR-Codes';
        }
      });
    } else if (status.isGranted) {
      setState(() {
        _isPermissionGranted = true;
        _isLoading = false;
      });
    } else {
      setState(() {
        _isPermissionGranted = false;
        _isLoading = false;
        _errorMessage = 'Kamera-Berechtigung wurde verweigert';
      });
    }
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasScanned) return; // Verhindert mehrfaches Scannen
    
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? scannedData = barcode.rawValue;
      
      if (scannedData != null && scannedData.isNotEmpty) {
        setState(() {
          _hasScanned = true;
        });
        
        // Kurze Verzögerung für bessere UX
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            Navigator.of(context).pop(scannedData);
          }
        });
        
        // Debug-Ausgabe
        print('QR-Code erkannt: $scannedData');
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR-Code scannen'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: cameraController.torchState,
              builder: (context, state, child) {
                switch (state) {
                  case TorchState.off:
                    return const Icon(Icons.flash_off, color: Colors.grey);
                  case TorchState.on:
                    return const Icon(Icons.flash_on, color: Colors.yellow);
                }
              },
            ),
            onPressed: () => cameraController.toggleTorch(),
          ),
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: cameraController.cameraFacingState,
              builder: (context, state, child) {
                return const Icon(Icons.flip_camera_ios);
              },
            ),
            onPressed: () => cameraController.switchCamera(),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (!_isPermissionGranted) {
      return _buildPermissionError();
    }

    return Stack(
      children: [
        MobileScanner(
          controller: cameraController,
          onDetect: _onDetect,
        ),
        _buildScannerOverlay(),
        _buildInstructions(),
      ],
    );
  }

  Widget _buildPermissionError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt_outlined, 
              size: 64, 
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: AppTheme.spacingL),
            Text(
              _errorMessage ?? 'Kamera-Berechtigung erforderlich',
              style: AppTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingM),
            const Text(
              'Um QR-Codes zu scannen, benötigt die App Zugriff auf die Kamera.',
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingL),
            ElevatedButton(
              onPressed: () async {
                await openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Einstellungen öffnen'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerOverlay() {
    return CustomPaint(
      painter: ScannerOverlayPainter(),
      child: Container(),
    );
  }

  Widget _buildInstructions() {
    return Positioned(
      bottom: 100,
      left: 0,
      right: 0,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.qr_code_scanner,
              color: Colors.white,
              size: 32,
            ),
            SizedBox(height: AppTheme.spacingS),
            Text(
              'Halten Sie den QR-Code in den Rahmen',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTheme.spacingXS),
            Text(
              'Der API Token wird automatisch erkannt',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final overlayWidth = size.width;
    final overlayHeight = size.height;

    // Cutout-Größe berechnen (quadratisch)
    final cutoutSize = overlayWidth * 0.7;
    final cutoutLeft = (overlayWidth - cutoutSize) / 2;
    final cutoutTop = (overlayHeight - cutoutSize) / 2;

    final cutoutRect = Rect.fromLTWH(cutoutLeft, cutoutTop, cutoutSize, cutoutSize);

    // Overlay-Bereiche (außerhalb des Cutouts)
    final topRect = Rect.fromLTWH(0, 0, overlayWidth, cutoutTop);
    final bottomRect = Rect.fromLTWH(0, cutoutTop + cutoutSize, overlayWidth, overlayHeight - cutoutTop - cutoutSize);
    final leftRect = Rect.fromLTWH(0, cutoutTop, cutoutLeft, cutoutSize);
    final rightRect = Rect.fromLTWH(cutoutLeft + cutoutSize, cutoutTop, overlayWidth - cutoutLeft - cutoutSize, cutoutSize);

    final overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    // Overlay-Bereiche zeichnen
    canvas.drawRect(topRect, overlayPaint);
    canvas.drawRect(bottomRect, overlayPaint);
    canvas.drawRect(leftRect, overlayPaint);
    canvas.drawRect(rightRect, overlayPaint);

    // Scanner-Rahmen zeichnen
    final borderPaint = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    const cornerLength = 30.0;
    const cornerThickness = 4.0;

    // Ecken zeichnen
    final cornerPaint = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.fill;

    // Obere linke Ecke
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft, cutoutTop, cornerLength, cornerThickness),
      cornerPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft, cutoutTop, cornerThickness, cornerLength),
      cornerPaint,
    );

    // Obere rechte Ecke
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft + cutoutSize - cornerLength, cutoutTop, cornerLength, cornerThickness),
      cornerPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft + cutoutSize - cornerThickness, cutoutTop, cornerThickness, cornerLength),
      cornerPaint,
    );

    // Untere linke Ecke
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft, cutoutTop + cutoutSize - cornerThickness, cornerLength, cornerThickness),
      cornerPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft, cutoutTop + cutoutSize - cornerLength, cornerThickness, cornerLength),
      cornerPaint,
    );

    // Untere rechte Ecke
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft + cutoutSize - cornerLength, cutoutTop + cutoutSize - cornerThickness, cornerLength, cornerThickness),
      cornerPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(cutoutLeft + cutoutSize - cornerThickness, cutoutTop + cutoutSize - cornerLength, cornerThickness, cornerLength),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
