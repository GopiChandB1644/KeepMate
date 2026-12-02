import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' hide TextLine;
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';

class ParsedOcrResult {
  final String rawText;
  final String? title;
  final String? providerOrSeller;
  final String? documentOrPolicyNumber;
  final String? vehicleNumber;
  final DateTime? startDate;
  final DateTime? expiryDate;
  final double? amount;
  final ItemSubcategory? detectedSubcategory;
  final bool noExpiryDocument;
  final double confidence; // 0.0 to 1.0
  final List<String> detectedFields;

  const ParsedOcrResult({
    required this.rawText,
    this.title,
    this.providerOrSeller,
    this.documentOrPolicyNumber,
    this.vehicleNumber,
    this.startDate,
    this.expiryDate,
    this.amount,
    this.detectedSubcategory,
    this.noExpiryDocument = false,
    this.confidence = 0.8,
    this.detectedFields = const [],
  });
}

class OcrParserService {
  const OcrParserService();

  static const MethodChannel _pdfChannel =
      MethodChannel('com.keepremind.app/pdf_renderer');
  static const MethodChannel _legacyPdfChannel =
      MethodChannel('com.keepmate.app/pdf_renderer');

  /// Extracts full text from any supported file (PDF or Image).
  static Future<String> extractText(File file) async {
    final path = file.path.toLowerCase();
    if (path.endsWith('.pdf')) {
      return extractTextFromPdf(file);
    } else {
      return extractTextFromImage(file);
    }
  }

  /// Extracts text from PDF documents.
  /// 1. Tries digital text extraction with spatial row sorting.
  /// 2. If the PDF is scanned (image-based with empty text stream),
  ///    renders the first page to an image and runs on-device ML Kit OCR.
  static Future<String> extractTextFromPdf(File file) async {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return '';

      String extractedText = '';

      try {
        final document = PdfDocument(inputBytes: bytes);
        final lines = PdfTextExtractor(document).extractTextLines();
        document.dispose();

        if (lines.isNotEmpty) {
          extractedText = _reconstructPdfSpatialRows(lines);
        }

        if (extractedText.trim().length < 25) {
          final fallbackDoc = PdfDocument(inputBytes: bytes);
          final raw = PdfTextExtractor(fallbackDoc).extractText();
          fallbackDoc.dispose();
          if (raw.trim().length > extractedText.trim().length) {
            extractedText = raw;
          }
        }
      } catch (e) {
        debugPrint('OcrParserService: Syncfusion PDF extract note: $e');
      }

      // Check if digital text has meaningful content (>= 40 alphanumeric characters
      // AND contains words/digits typical of bills/documents)
      final letterCount =
          RegExp(r'[a-zA-Z0-9]').allMatches(extractedText).length;
      final hasMeaningfulContent = letterCount >= 40 &&
          (RegExp(r'\d{2}').hasMatch(extractedText) ||
              extractedText.toLowerCase().contains('bill') ||
              extractedText.toLowerCase().contains('invoice') ||
              extractedText.toLowerCase().contains('date') ||
              extractedText.toLowerCase().contains('policy') ||
              extractedText.toLowerCase().contains('certificate'));

      if (hasMeaningfulContent) {
        debugPrint(
            'OcrParserService: Digital PDF text extracted successfully (${extractedText.length} chars)');
        return extractedText;
      }

      // Otherwise, the PDF is a scanned document (e.g. photos/scans of RC front & back)!
      // Render pages via native PdfRenderer and run Google ML Kit OCR on each page.
      debugPrint(
          'OcrParserService: Scanned image PDF detected, rendering pages for ML Kit OCR...');
      final renderedImagePaths =
          await _renderPdfPagesViaNative(file.path, maxPages: 4);

      if (renderedImagePaths.isNotEmpty) {
        final pageTexts = <String>[];
        for (var i = 0; i < renderedImagePaths.length; i++) {
          final pagePath = renderedImagePaths[i];
          final pageFile = File(pagePath);
          if (pageFile.existsSync()) {
            final pageText = await extractTextFromImage(pageFile);
            try {
              pageFile.deleteSync();
            } catch (_) {}
            if (pageText.trim().isNotEmpty) {
              pageTexts.add('--- PAGE ${i + 1} ---\n$pageText');
            }
          }
        }
        if (pageTexts.isNotEmpty) {
          final combined = pageTexts.join('\n\n');
          debugPrint(
              'OcrParserService: Extracted OCR text from ${pageTexts.length} rendered pages (${combined.length} chars)');
          return combined;
        }
      }

      return extractedText;
    } catch (e) {
      debugPrint('OcrParserService: PDF text extraction error: $e');
      return '';
    }
  }

  static Future<List<String>> _renderPdfPagesViaNative(String pdfPath,
      {int maxPages = 4}) async {
    for (final channel in [_pdfChannel, _legacyPdfChannel]) {
      try {
        final result =
            await channel.invokeMethod<List<dynamic>>('renderPages', {
          'path': pdfPath,
          'maxPages': maxPages,
        });
        if (result != null && result.isNotEmpty) {
          return result.map((e) => e.toString()).toList();
        }
      } catch (_) {}
      try {
        final single = await channel
            .invokeMethod<String>('renderFirstPage', {'path': pdfPath});
        if (single != null) return [single];
      } catch (_) {}
    }
    return [];
  }

  /// On-device machine learning OCR via Google ML Kit for photos & images.
  /// Reconstructs 2D spatial rows so column-based tables (labels on left, values on right)
  /// are joined onto the same line for accurate parsing.
  static Future<String> extractTextFromImage(File file) async {
    try {
      final inputImage = InputImage.fromFile(file);
      final textRecognizer =
          TextRecognizer(script: TextRecognitionScript.latin);
      final recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      final allLines = <TextLine>[];
      for (final block in recognizedText.blocks) {
        allLines.addAll(block.lines);
      }

      if (allLines.isEmpty) {
        return recognizedText.text;
      }

      // Reconstruct horizontal spatial rows
      final spatialText = _reconstructSpatialRows(allLines);
      // Combine spatially reconstructed text with original block text
      return '$spatialText\n\n--- RAW BLOCKS ---\n${recognizedText.text}';
    } catch (e) {
      debugPrint('OcrParserService: Image OCR error: $e');
      return '';
    }
  }

  /// Groups recognized ML Kit lines that are on the same vertical level into a single row,
  /// ordered left-to-right.
  static String _reconstructSpatialRows(List<TextLine> lines) {
    if (lines.isEmpty) return '';

    // Sort all lines top-to-bottom by vertical center
    final sorted = List<TextLine>.from(lines)
      ..sort((a, b) {
        final aCenter = (a.boundingBox.top + a.boundingBox.bottom) / 2;
        final bCenter = (b.boundingBox.top + b.boundingBox.bottom) / 2;
        return aCenter.compareTo(bCenter);
      });

    final rows = <List<TextLine>>[];
    for (final line in sorted) {
      final lineCenter = (line.boundingBox.top + line.boundingBox.bottom) / 2;
      final lineHeight = max(10.0, line.boundingBox.height);

      bool placed = false;
      for (final row in rows) {
        final rowCenter =
            (row.first.boundingBox.top + row.first.boundingBox.bottom) / 2;
        final rowHeight = max(10.0, row.first.boundingBox.height);
        final tolerance = max(lineHeight, rowHeight) * 0.65;

        if ((lineCenter - rowCenter).abs() <= tolerance) {
          row.add(line);
          placed = true;
          break;
        }
      }

      if (!placed) {
        rows.add([line]);
      }
    }

    final buffer = StringBuffer();
    for (final row in rows) {
      // Sort elements in each row from left to right
      row.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
      final lineText =
          row.map((l) => l.text.trim()).where((t) => t.isNotEmpty).join('   ');
      if (lineText.isNotEmpty) {
        buffer.writeln(lineText);
      }
    }

    return buffer.toString();
  }

  /// Groups Syncfusion PDF TextLines into spatial rows
  static String _reconstructPdfSpatialRows(List<dynamic> lines) {
    if (lines.isEmpty) return '';

    final sorted = List<dynamic>.from(lines)
      ..sort((a, b) {
        final aTop = a.bounds.top as double;
        final bTop = b.bounds.top as double;
        return aTop.compareTo(bTop);
      });

    final rows = <List<dynamic>>[];
    for (final line in sorted) {
      final top = line.bounds.top as double;
      final height = max(8.0, line.bounds.height as double);

      bool placed = false;
      for (final row in rows) {
        final rTop = row.first.bounds.top as double;
        final rHeight = max(8.0, row.first.bounds.height as double);
        final tol = max(height, rHeight) * 0.6;
        if ((top - rTop).abs() <= tol) {
          row.add(line);
          placed = true;
          break;
        }
      }

      if (!placed) {
        rows.add([line]);
      }
    }

    final buffer = StringBuffer();
    for (final row in rows) {
      row.sort((a, b) =>
          (a.bounds.left as double).compareTo(b.bounds.left as double));
      final lineText = row
          .map((l) => l.text.toString().trim())
          .where((t) => t.isNotEmpty)
          .join('   ');
      if (lineText.isNotEmpty) {
        buffer.writeln(lineText);
      }
    }
    return buffer.toString();
  }

  // Regex for amounts, due totals, bills, premiums, demand
  static final RegExp _amountRegex = RegExp(
    r'(?:bill\s+amount|current\s+demand|total\s+(?:amount\s+due|payable|amount|due|premium)|net\s+(?:payable|amount)|amount\s+due|grand\s+total|total\s+due|recharge\s+amount|premium\s+amount|total|amount|premium|fee|inr|rs\.?|₹)\s*[:\-]?\s*(?:inr|rs\.?|₹)?\s*([0-9]+(?:,[0-9]{2,3})*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  // Standalone amount regex (e.g. ₹ 256.00 or 1,450.00)
  static final RegExp _currencyRegex = RegExp(
    r'(?:₹|rs\.?|inr)\s*([0-9]+(?:,[0-9]{2,3})*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  // Numeric date regex: dd/MM/yyyy, dd-MM-yyyy, dd.MM.yyyy, yyyy-MM-dd, dd/MM/yy, dd-MM-yy
  static final RegExp _numericDateRegex = RegExp(
    r'\b(\d{1,2}[/\-\.]\d{1,2}[/\-\.]\d{2,4})\b',
  );

  // Text month date regex: 20 Dec 2026, 20-Dec-2026, 20 December 2026, 25 Nov 26
  static final RegExp _textMonthDateRegex = RegExp(
    r'\b(\d{1,2}[\s\-\/](?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)[\s\-\/,]\s*\d{2,4})\b',
    caseSensitive: false,
  );

  // Month-Year date regex: 11/26, 12/2026, Nov 2026 (common on cards, food packs, medicine)
  static final RegExp _monthYearDateRegex = RegExp(
    r'\b((?:0[1-9]|1[0-2])[/\-\.](?:20)?\d{2})\b',
  );

  // Service / Consumer / Account / Policy / Document / Bill / Order Number
  static final RegExp _docNumberRegex = RegExp(
    r'(?:unique\s+service(?:\s+(?:no|num|number|id))?|service\s+(?:no|num|number|id)|consumer\s+(?:no|num|number|id)|account\s+(?:no|num|number|id)|ca\s+(?:no|num|number|id)|customer\s+(?:no|num|number|id)|connection\s+(?:no|num|number|id)|policy\s+(?:no|num|number|id)|certificate\s+(?:no|num|number|id)|invoice\s+(?:no|num|number|id)|bill\s+(?:no|num|number|id)|dl\s+(?:no|num|number|id)|licen[cs]e\s+(?:no|num|number|id)|reg(?:istration)?\s+(?:no|num|number|id)|order\s+(?:no|num|number|id|#)|reference\s+(?:no|num|number|id)?|ref\s+(?:no|num|number|id)?|serial\s+(?:no|num|number|id)?|s/n|k\s*no|rr\s*no|uscno(?:\s+(?:no|num|number|id))?|meter\s*(?:no|num|number|id)?|pan(?:\s+(?:no|num|number|id))?|aadhaar(?:\s+(?:no|num|number|id))?|uid(?:\s+(?:no|num|number|id))?|passport(?:\s+(?:no|num|number|id))?)\s*[:\-#]?\s*([A-Za-z0-9\-\/]{4,30})',
    caseSensitive: false,
  );

  // Valid Indian State & UT codes
  static const Set<String> _indianStateCodes = {
    'AN',
    'AP',
    'AR',
    'AS',
    'BR',
    'CH',
    'CG',
    'DD',
    'DL',
    'DN',
    'GA',
    'GJ',
    'HR',
    'HP',
    'JH',
    'JK',
    'KA',
    'KL',
    'LA',
    'LD',
    'MP',
    'MH',
    'MN',
    'ML',
    'MZ',
    'NL',
    'OD',
    'OR',
    'PB',
    'PY',
    'RJ',
    'SK',
    'TN',
    'TR',
    'TS',
    'UK',
    'UA',
    'UP',
    'WB',
    'BH',
  };

  // Indian vehicle registration format: KA01AB1234, AP 04 TE 1234, DL-1C-A-1234, 22 BH 1234 AA
  static final RegExp _vehicleRegex = RegExp(
    r'\b([A-Z]{2}[\s\-]?[0-9]{1,2}[\s\-]?[A-Z]{1,3}[\s\-]?[0-9]{4})\b|\b([0-9]{2}[\s\-]?BH[\s\-]?[0-9]{4}[\s\-]?[A-Z]{1,2})\b',
    caseSensitive: false,
  );

  static final RegExp _labeledVehicleRegex = RegExp(
    r'(?:reg(?:n|istration)?(?:\.|\s)*(?:no|num|number)?|vehicle(?:\.|\s)*(?:no|num|number)?)\s*[:\-]?\s*([A-Z]{2}[\s\-]?[0-9]{1,2}[\s\-]?[A-Z]{1,3}[\s\-]?[0-9]{3,4}|[0-9]{2}[\s\-]?BH[\s\-]?[0-9]{4}[\s\-]?[A-Z]{1,2})\b',
    caseSensitive: false,
  );

  static final RegExp _chassisRegex = RegExp(
    r'(?:chassis|chasis)(?:\.|\s)*(?:no|num|number)?\s*[:\-]?\s*([A-Za-z0-9]{8,25})',
    caseSensitive: false,
  );

  static final RegExp _engineRegex = RegExp(
    r'engine(?:\.|\s)*(?:no|num|number)?\s*[:\-]?\s*([A-Za-z0-9]{5,25})',
    caseSensitive: false,
  );

  static String? _extractVehicleNumber(String text) {
    // Check labeled line first
    final labeled = _labeledVehicleRegex.firstMatch(text);
    if (labeled != null) {
      final raw = labeled.group(1)?.trim();
      if (raw != null) {
        final clean = raw.replaceAll(RegExp(r'[\s\-]+'), '').toUpperCase();
        if (_isValidVehicle(clean)) return clean;
      }
    }

    // Check all general vehicle regex matches
    final matches = _vehicleRegex.allMatches(text);
    for (final m in matches) {
      final raw = m.group(0)?.trim();
      if (raw != null) {
        final clean = raw.replaceAll(RegExp(r'[\s\-]+'), '').toUpperCase();
        if (_isValidVehicle(clean)) return clean;
      }
    }
    return null;
  }

  static bool _isValidVehicle(String clean) {
    if (clean.length < 7 || clean.length > 11) return false;
    if (RegExp(r'^[0-9]{2}BH[0-9]{4}[A-Z]{1,2}$').hasMatch(clean)) return true;
    final prefix = clean.substring(0, 2);
    if (!_indianStateCodes.contains(prefix)) return false;
    return RegExp(r'^[A-Z]{2}[0-9]{1,2}[A-Z]{1,3}[0-9]{4}$').hasMatch(clean);
  }

  // Dedicated regex for Indian Driving Licence numbers
  // Matches formats like: AP07 20180001234, DL-1420110012345, MH02-20150005678, KA01/2019/0001234
  static final RegExp _labeledDlRegex = RegExp(
    r'(?:(?:driving\s+licen[cs]e|dl|d\.l\.|licen[cs]e)\s*(?:\.|\s)*(?:no|num|number|#))\s*[:\-#]?\s*([A-Za-z]{2}[\s\-]?[0-9]{2}[\s\-]?(?:19|20)?\d{2}[\s\-]?[0-9]{4,8}|[A-Za-z0-9\-\/]{6,25})',
    caseSensitive: false,
  );

  static final RegExp _standaloneDlRegex = RegExp(
    r'\b([A-Z]{2}[0-9]{2}[\s\-]?(?:19|20)\d{2}[\s\-]?[0-9]{5,7})\b|\b([A-Z]{2}[0-9]{2}/(?:19|20)\d{2}/[0-9]{5,7})\b',
    caseSensitive: false,
  );

  static String? _extractDrivingLicenceNumber(String text) {
    final labeledMatch = _labeledDlRegex.firstMatch(text);
    if (labeledMatch != null) {
      final raw = labeledMatch.group(1)?.trim();
      if (raw != null &&
          raw.length >= 8 &&
          !_docNumberStopWords.contains(raw.toLowerCase())) {
        return raw.replaceAll(RegExp(r'\s+'), ' ');
      }
    }

    final standaloneMatch = _standaloneDlRegex.firstMatch(text);
    if (standaloneMatch != null) {
      final raw =
          (standaloneMatch.group(1) ?? standaloneMatch.group(2))?.trim();
      if (raw != null && !_docNumberStopWords.contains(raw.toLowerCase())) {
        final stateCode = raw.substring(0, 2).toUpperCase();
        if (_indianStateCodes.contains(stateCode)) {
          return raw.replaceAll(RegExp(r'\s+'), ' ');
        }
      }
    }
    return null;
  }

  // Stop words that must NOT be mistaken for document numbers
  static final Set<String> _docNumberStopWords = {
    'payment',
    'amount',
    'details',
    'online',
    'please',
    'submit',
    'proceed',
    'number',
    'service',
    'central',
    'demand',
    'arrear',
    'reconnection',
    'circle',
    'customer',
    'prakasam',
    'guntur',
    'status',
    'pending',
    'success',
    'bill',
    'invoice',
    'policy',
    'receipt',
    'licence',
    'license',
    'driving',
    'sarathi',
    'parivahan',
    'transport',
    'government',
    'govt',
    'union',
    'republic',
    'department',
  };

  ParsedOcrResult parse({
    required String text,
    ItemSubcategory? expectedSubcategory,
  }) {
    if (text.trim().isEmpty) {
      return const ParsedOcrResult(rawText: '');
    }

    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final detected = <String>[];

    String? detectedTitle;
    String? detectedProvider;
    String? detectedNumber;
    String? detectedVehicle;
    DateTime? detectedStart;
    DateTime? detectedExpiry;
    double? detectedAmount;
    ItemSubcategory? detectedSubcategory;
    bool noExpiryDocument = false;

    final lowerFullText = text.toLowerCase();

    // 1. Detect Vehicle Registration Number first
    detectedVehicle = _extractVehicleNumber(text);
    if (detectedVehicle != null) {
      detected.add(AppStrings.ocrVehicleField.trSafe({'value': detectedVehicle}));
    }

    // 2. Detect subcategory & smart title from text contents
    // Official Government & Identity Documents FIRST (prevents false-positive insurance/bill matches)
    final isDrivingLicence = lowerFullText.contains('driving licence') ||
        lowerFullText.contains('driving license') ||
        lowerFullText.contains('driver licence') ||
        lowerFullText.contains('driver license') ||
        lowerFullText.contains('licence to drive') ||
        lowerFullText.contains('license to drive') ||
        lowerFullText.contains('indian union driving') ||
        lowerFullText.contains('form 7') ||
        lowerFullText.contains('form-7') ||
        lowerFullText.contains('form no 7') ||
        lowerFullText.contains('form no. 7') ||
        lowerFullText.contains('form 7a') ||
        lowerFullText.contains('sarathi') ||
        lowerFullText.contains('parivahan') ||
        lowerFullText.contains('dl no') ||
        lowerFullText.contains('dl. no') ||
        lowerFullText.contains('d.l. no') ||
        lowerFullText.contains('d.l.no') ||
        (lowerFullText.contains('transport') &&
            (lowerFullText.contains('licen') ||
                lowerFullText.contains('lmv') ||
                lowerFullText.contains('mcwg') ||
                lowerFullText.contains('cov'))) ||
        (lowerFullText.contains('validity') &&
            (lowerFullText.contains('nt') ||
                lowerFullText.contains('tr') ||
                lowerFullText.contains('cov') ||
                lowerFullText.contains('non-transport')));

    final isVehicleRc = !isDrivingLicence &&
        (lowerFullText.contains('registration certificate') ||
            lowerFullText.contains('certificate of registration') ||
            lowerFullText.contains('form 23') ||
            lowerFullText.contains('form-23') ||
            lowerFullText.contains('form no 23') ||
            lowerFullText.contains('form no. 23') ||
            lowerFullText.contains('motor vehicles department') ||
            lowerFullText.contains('chassis no') ||
            lowerFullText.contains('chasis no') ||
            lowerFullText.contains('engine no') ||
            (detectedVehicle != null &&
                (lowerFullText.contains('transport') ||
                    lowerFullText.contains('rto') ||
                    lowerFullText.contains('fitness') ||
                    lowerFullText.contains('regn upto') ||
                    lowerFullText.contains('reg. upto') ||
                    lowerFullText.contains('regn. no') ||
                    lowerFullText.contains('regn no') ||
                    lowerFullText.contains('regn date'))));

    final isPassport = lowerFullText.contains('passport') ||
        (lowerFullText.contains('republic of india') &&
            lowerFullText.contains('pass'));

    final isPanCard = lowerFullText.contains('pan card') ||
        lowerFullText.contains('permanent account number') ||
        lowerFullText.contains('income tax department');

    final isAadhaar = lowerFullText.contains('aadhaar') ||
        lowerFullText.contains('uidai') ||
        lowerFullText.contains('unique identification authority');

    if (isDrivingLicence) {
      detectedSubcategory = ItemSubcategory.document;
      final dlNum = _extractDrivingLicenceNumber(text);
      if (dlNum != null) {
        detectedNumber = dlNum;
        detected.add(AppStrings.ocrDlNumberField.trSafe({'value': dlNum}));
        detectedTitle =
            AppStrings.ocrDlTitleWithNum.trSafe({'number': dlNum});
      } else {
        detectedTitle = AppStrings.drivingLicence.trSafe();
      }
      detectedProvider ??= _findProviderName(lines, [
            'transport department',
            'ministry of road transport',
            'parivahan',
            'sarathi',
            'government of',
            'govt of',
            'rto',
          ]) ??
          AppStrings.ocrTransportDept.trSafe();
    } else if (isVehicleRc) {
      detectedSubcategory = ItemSubcategory.document;
      detectedTitle = detectedVehicle != null
          ? AppStrings.ocrVehicleRcWithNum.trSafe({'number': detectedVehicle})
          : AppStrings.ocrVehicleRcFullTitle.trSafe();
      detectedProvider ??= _findProviderName(lines, [
            'transport department',
            'government of',
            'govt of',
            'motor vehicles',
            'rto',
          ]) ??
          AppStrings.ocrTransportDept.trSafe();
    } else if (isPassport) {
      detectedSubcategory = ItemSubcategory.document;
      detectedTitle = AppStrings.passportTitle.trSafe();
      detectedProvider ??= 'Passport Seva';
    } else if (isPanCard) {
      detectedSubcategory = ItemSubcategory.document;
      noExpiryDocument = true;
      detectedTitle = AppStrings.ocrPanCardTitle.trSafe();
      detectedProvider ??= AppStrings.ocrIncomeTaxDept.trSafe();
    } else if (isAadhaar) {
      detectedSubcategory = ItemSubcategory.document;
      noExpiryDocument = true;
      detectedTitle = AppStrings.ocrAadhaarCardTitle.trSafe();
      detectedProvider ??= 'UIDAI';
    } else if (lowerFullText.contains('electricity') ||
        lowerFullText.contains('power distribution') ||
        lowerFullText.contains('central power') ||
        lowerFullText.contains('southern power') ||
        lowerFullText.contains('eastern power') ||
        lowerFullText.contains('apcpdcl') ||
        lowerFullText.contains('apspdcl') ||
        lowerFullText.contains('apepdcl') ||
        lowerFullText.contains('tsspdcl') ||
        lowerFullText.contains('tsnpdcl') ||
        lowerFullText.contains('bescom') ||
        lowerFullText.contains('tata power') ||
        lowerFullText.contains('adani electricity') ||
        lowerFullText.contains('torrent power') ||
        lowerFullText.contains('bses') ||
        lowerFullText.contains('uppcl') ||
        lowerFullText.contains('kseb') ||
        lowerFullText.contains('tneb') ||
        lowerFullText.contains('pspcl') ||
        lowerFullText.contains('dhbvn') ||
        lowerFullText.contains('wbsedcl')) {
      detectedSubcategory = ItemSubcategory.bill;
      detectedTitle = AppStrings.ocrElectricityBillTitle.trSafe();
      detectedProvider ??= _findProviderName(lines, [
        'central power',
        'distribution corporation',
        'apcpdcl',
        'apspdcl',
        'apepdcl',
        'tsspdcl',
        'tsnpdcl',
        'bescom',
        'tata power',
        'adani electricity',
        'bses',
        'torrent power',
        'uppcl',
        'kseb',
        'tneb',
        'pspcl',
      ]);
    } else if (lowerFullText.contains('broadband') ||
        lowerFullText.contains('airtel') ||
        lowerFullText.contains('jio') ||
        lowerFullText.contains('fibernet') ||
        lowerFullText.contains('act fiber') ||
        lowerFullText.contains('bsnl') ||
        lowerFullText.contains('tata play') ||
        lowerFullText.contains('hathway')) {
      detectedSubcategory = ItemSubcategory.bill;
      detectedTitle = AppStrings.ocrBroadbandBillTitle.trSafe();
      detectedProvider ??= _findProviderName(lines, [
        'airtel',
        'jio',
        'act fibernet',
        'act fiber',
        'bsnl',
        'tata play',
        'hathway'
      ]);
    } else if (lowerFullText.contains('gas') ||
        lowerFullText.contains('indane') ||
        lowerFullText.contains('hp gas') ||
        lowerFullText.contains('bharat gas') ||
        lowerFullText.contains('igl') ||
        lowerFullText.contains('mgl') ||
        lowerFullText.contains('adani gas')) {
      detectedSubcategory = ItemSubcategory.bill;
      detectedTitle = AppStrings.ocrLpgGasBillTitle.trSafe();
      detectedProvider ??= _findProviderName(
          lines, ['indane', 'hp gas', 'bharat gas', 'igl', 'mgl', 'adani gas']);
    } else if (lowerFullText.contains('water bill') ||
        lowerFullText.contains('bwssb') ||
        lowerFullText.contains('jal board') ||
        lowerFullText.contains('hmwssb')) {
      detectedSubcategory = ItemSubcategory.bill;
      detectedTitle = AppStrings.ocrWaterBillTitle.trSafe();
      detectedProvider ??=
          _findProviderName(lines, ['bwssb', 'jal board', 'hmwssb', 'water']);
    } else if (lowerFullText.contains('insurance') ||
        lowerFullText.contains('policy schedule') ||
        lowerFullText.contains('policy certificate') ||
        lowerFullText.contains('policy number') ||
        lowerFullText.contains('hdfc ergo') ||
        lowerFullText.contains('star health') ||
        lowerFullText.contains('icici lombard') ||
        lowerFullText.contains('bajaj allianz') ||
        lowerFullText.contains('care health') ||
        lowerFullText.contains('new india assurance') ||
        lowerFullText.contains('united india insurance') ||
        lowerFullText.contains('national insurance') ||
        lowerFullText.contains('oriental insurance') ||
        lowerFullText.contains('acko') ||
        lowerFullText.contains('tata aig') ||
        lowerFullText.contains('digit insurance') ||
        lowerFullText.contains('max bupa') ||
        lowerFullText.contains('niva bupa') ||
        lowerFullText.contains('sbi general') ||
        lowerFullText.contains('sbi life') ||
        lowerFullText.contains('max life') ||
        RegExp(r'\b(?:lic\s+of\s+india|life\s+insurance\s+corporation|lic|l\.i\.c)\b',
                caseSensitive: false)
            .hasMatch(lowerFullText)) {
      detectedSubcategory = ItemSubcategory.insurance;
      detectedTitle = AppStrings.ocrInsurancePolicyTitle.trSafe();
      detectedProvider ??= _findProviderName(lines, [
        'hdfc ergo',
        'star health',
        'lic of india',
        'life insurance corporation',
        'lic',
        'icici lombard',
        'bajaj allianz',
        'care health',
        'acko',
        'new india assurance',
        'united india',
      ]);
    } else if (lowerFullText.contains('warranty') ||
        lowerFullText.contains('guarantee')) {
      detectedSubcategory = ItemSubcategory.warranty;
      detectedTitle = AppStrings.ocrWarrantyCardTitle.trSafe();
    } else if (lowerFullText.contains('tax invoice') ||
        lowerFullText.contains('invoice') ||
        lowerFullText.contains('amazon') ||
        lowerFullText.contains('flipkart')) {
      detectedSubcategory = ItemSubcategory.purchase;
      detectedTitle = AppStrings.ocrPurchaseInvoiceTitle.trSafe();
      detectedProvider ??= _findProviderName(lines,
          ['amazon', 'flipkart', 'retail', 'technologies', 'private limited']);
    } else if (lowerFullText.contains('best before') ||
        (lowerFullText.contains('expiry date') &&
            lowerFullText.contains('batch'))) {
      detectedSubcategory = ItemSubcategory.grocery;
      detectedTitle = lines.isNotEmpty
          ? lines.first
          : AppStrings.ocrGroceryItemTitle.trSafe();
    }

    // 2. Detect Amounts (including adjacent row support)
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineLower = line.toLowerCase();

      // Skip lines that are purely dates or account numbers
      if (lineLower.contains('date') &&
          !lineLower.contains('amount') &&
          !lineLower.contains('demand') &&
          !lineLower.contains('due') &&
          !lineLower.contains('total')) {
        continue;
      }

      final match = _amountRegex.firstMatch(line);
      if (match != null) {
        final clean = match.group(1)?.replaceAll(',', '');
        if (clean != null) {
          final val = double.tryParse(clean);
          if (val != null && val > 0) {
            detectedAmount = val;
            break;
          }
        }
      }

      // Check next line if current line is a label ending with colon or keyword
      if (i + 1 < lines.length) {
        if (lineLower.contains('bill amount') ||
            lineLower.contains('current demand') ||
            lineLower.contains('total amount') ||
            lineLower.contains('net payable') ||
            lineLower.contains('total due') ||
            lineLower.contains('grand total')) {
          final nextLine = lines[i + 1];
          final nextMatch = RegExp(
                  r'^[:\-]?\s*(?:₹|rs\.?|inr)?\s*([0-9]+(?:,[0-9]{2,3})*(?:\.[0-9]{1,2})?)',
                  caseSensitive: false)
              .firstMatch(nextLine);
          if (nextMatch != null) {
            final clean = nextMatch.group(1)?.replaceAll(',', '');
            if (clean != null) {
              final val = double.tryParse(clean);
              if (val != null && val > 0) {
                detectedAmount = val;
                break;
              }
            }
          }
        }
      }
    }

    // Fallback: standalone currency symbols (₹ 256.00)
    if (detectedAmount == null) {
      for (final line in lines) {
        final cMatch = _currencyRegex.firstMatch(line);
        if (cMatch != null) {
          final clean = cMatch.group(1)?.replaceAll(',', '');
          if (clean != null) {
            final val = double.tryParse(clean);
            if (val != null && val > 0) {
              detectedAmount = val;
              break;
            }
          }
        }
      }
    }

    if (detectedAmount != null) {
      detected.add(
        AppStrings.ocrAmountField.trSafe({
          'value': detectedAmount
              .toStringAsFixed(detectedAmount % 1 == 0 ? 0 : 2),
        }),
      );
    }

    // 3. Detect Document / Service / Policy Number
    if (detectedNumber == null) {
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final docMatch = _docNumberRegex.firstMatch(line);
        if (docMatch != null) {
          final num = docMatch.group(1)?.trim();
          if (num != null &&
              num.length >= 4 &&
              !_docNumberStopWords.contains(num.toLowerCase())) {
            // Reject purely alpha tokens unless formatted like PAN / DL
            if (RegExp(r'\d').hasMatch(num) ||
                RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(num)) {
              detectedNumber = num;
              detected.add(AppStrings.ocrDocServiceNoField
                  .trSafe({'value': detectedNumber}));
              break;
            }
          }
        }

        // Check next line if current line has label like "Unique Service Number:"
        if (i + 1 < lines.length) {
          final lineLower = line.toLowerCase();
          if (lineLower.contains('service number') ||
              lineLower.contains('consumer number') ||
              lineLower.contains('account number') ||
              lineLower.contains('policy number') ||
              lineLower.contains('invoice number')) {
            final nextCandidate = lines[i + 1].trim();
            final cleanCandidate =
                nextCandidate.replaceAll(RegExp(r'^[:\-#\s]+'), '').trim();
            if (cleanCandidate.length >= 4 &&
                cleanCandidate.length <= 25 &&
                RegExp(r'\d').hasMatch(cleanCandidate) &&
                !_docNumberStopWords.contains(cleanCandidate.toLowerCase())) {
              detectedNumber = cleanCandidate;
              detected.add(AppStrings.ocrDocServiceNoField
                  .trSafe({'value': detectedNumber}));
              break;
            }
          }
        }
      }
    }

    // Fallback: If document number wasn't found, check vehicle number or chassis number
    if (detectedNumber == null && detectedVehicle != null) {
      detectedNumber = detectedVehicle;
      detected
          .add(AppStrings.ocrDocServiceNoField.trSafe({'value': detectedNumber}));
    } else if (detectedNumber == null) {
      final chMatch = _chassisRegex.firstMatch(text);
      if (chMatch != null) {
        final chNum = chMatch.group(1)?.trim().toUpperCase();
        if (chNum != null &&
            chNum.length >= 8 &&
            !_docNumberStopWords.contains(chNum.toLowerCase())) {
          detectedNumber = chNum;
          detected
              .add(AppStrings.ocrChassisNoField.trSafe({'value': detectedNumber}));
        }
      } else {
        final engMatch = _engineRegex.firstMatch(text);
        if (engMatch != null) {
          final engNum = engMatch.group(1)?.trim().toUpperCase();
          if (engNum != null &&
              engNum.length >= 6 &&
              !_docNumberStopWords.contains(engNum.toLowerCase())) {
            detectedNumber = engNum;
            detected
                .add(AppStrings.ocrEngineNoField.trSafe({'value': detectedNumber}));
          }
        }
      }
    }

    // 4. Detect Dates with per-date segment & multi-column table classification
    void recordParsedDate({
      required DateTime parsedDate,
      required _DateKind kind,
      bool allowUnlabeledFutureAsExpiry = true,
    }) {
      final formattedDate = DateFormat('dd/MM/yyyy').format(parsedDate);
      if (kind == _DateKind.dob) {
        detected.add(AppStrings.ocrDobField.trSafe({'date': formattedDate}));
        return;
      }
      if (kind == _DateKind.expiry) {
        if (detectedExpiry == null) {
          detectedExpiry = parsedDate;
          detected.add(
              AppStrings.ocrDueExpiryField.trSafe({'date': formattedDate}));
        }
        return;
      }
      if (kind == _DateKind.start) {
        if (detectedStart == null) {
          detectedStart = parsedDate;
          detected.add(
              AppStrings.ocrBillStartField.trSafe({'date': formattedDate}));
        }
        return;
      }

      // Unlabeled fallback: future dates default to target/expiry except on permanent IDs
      if (allowUnlabeledFutureAsExpiry &&
          !noExpiryDocument &&
          detectedExpiry == null &&
          parsedDate.isAfter(DateTime.now())) {
        detectedExpiry = parsedDate;
        detected
            .add(AppStrings.ocrTargetDateField.trSafe({'date': formattedDate}));
      } else if (detectedStart == null) {
        detectedStart = parsedDate;
        detected.add(AppStrings.ocrDateField.trSafe({'date': formattedDate}));
      }
    }

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineMatches = _extractLineDateMatches(line);

      if (lineMatches.isNotEmpty) {
        if (lineMatches.length == 1) {
          final kind = _classifyDateKind(line);
          recordParsedDate(parsedDate: lineMatches.first.date, kind: kind);
        } else {
          // Multiple dates on the same row (e.g. DL PDF columns merged onto 1 line):
          // pair each date with the label segment immediately preceding it.
          for (var idx = 0; idx < lineMatches.length; idx++) {
            final current = lineMatches[idx];
            final prevEnd = idx == 0 ? 0 : lineMatches[idx - 1].end;
            final labelSlice = line.substring(prevEnd, current.start);
            var kind = _classifyDateKind(labelSlice);
            if (kind == _DateKind.unknown && idx == 0) {
              // If first date precedes any trailing label, inspect full line cautiously
              kind = _DateKind.unknown;
            }
            recordParsedDate(
              parsedDate: current.date,
              kind: kind,
              allowUnlabeledFutureAsExpiry: kind == _DateKind.unknown &&
                  !_hasKeywordConflict(line),
            );
          }
        }
      } else if (i + 1 < lines.length) {
        // Label-only header row above a value row (including multi-column tables)
        final orderedKinds = _extractOrderedLabelKinds(line);
        if (orderedKinds.isNotEmpty) {
          final nextMatches = _extractLineDateMatches(lines[i + 1]);
          if (nextMatches.isNotEmpty) {
            for (var idx = 0; idx < nextMatches.length; idx++) {
              final kind = idx < orderedKinds.length
                  ? orderedKinds[idx]
                  : orderedKinds.last;
              recordParsedDate(parsedDate: nextMatches[idx].date, kind: kind);
            }
            i++; // Next row consumed as part of this table pair
          }
        }
      }
    }

    // Fallback title from clean first lines if not yet identified
    if (detectedTitle == null && lines.isNotEmpty) {
      for (final line in lines) {
        if (line.length >= 3 &&
            line.length <= 40 &&
            !line.contains(':') &&
            !line.toLowerCase().contains('http') &&
            !RegExp(r'^\d+$').hasMatch(line)) {
          detectedTitle = line;
          break;
        }
      }
    }

    // Fallback provider from lines
    if (detectedProvider == null && lines.length > 1) {
      for (final line in lines.take(5)) {
        if (line != detectedTitle &&
            line.length >= 4 &&
            line.length <= 45 &&
            !line.contains(':') &&
            !line.toLowerCase().contains('payment') &&
            !line.toLowerCase().contains('online') &&
            !line.toLowerCase().contains('please')) {
          detectedProvider = line;
          break;
        }
      }
    }

    final titlePrefix =
        AppStrings.ocrTitleField.trSafe({'value': ''}).trimRight();
    if (detectedTitle != null &&
        !detected.any((d) => d.startsWith(titlePrefix))) {
      detected.insert(
          0, AppStrings.ocrTitleField.trSafe({'value': detectedTitle}));
    }
    final providerPrefix =
        AppStrings.ocrProviderField.trSafe({'value': ''}).trimRight();
    if (detectedProvider != null &&
        !detected.any((d) => d.startsWith(providerPrefix))) {
      detected.insert(
          1, AppStrings.ocrProviderField.trSafe({'value': detectedProvider}));
    }

    final confidence =
        detected.isNotEmpty ? (detected.length >= 3 ? 0.95 : 0.75) : 0.2;

    return ParsedOcrResult(
      rawText: text,
      title: detectedTitle,
      providerOrSeller: detectedProvider,
      documentOrPolicyNumber: detectedNumber,
      vehicleNumber: detectedVehicle,
      startDate: detectedStart,
      expiryDate: detectedExpiry,
      amount: detectedAmount,
      detectedSubcategory: detectedSubcategory,
      noExpiryDocument: noExpiryDocument,
      confidence: confidence,
      detectedFields: detected,
    );
  }

  static final RegExp _orderedLabelPattern = RegExp(
    r'(date\s+of\s+birth|birth\s+date|year\s+of\s+birth|d\.o\.b|\bdob\b|\byob\b|'
    r'valid\s+from|date\s+of\s+issue|issue\s+date|issued\s+(?:on|date)|first\s+issue|\bdoi\b|'
    r'date\s+of\s+commencement|commencement|regn\.?\s+date|date\s+of\s+reg(?:n|istration)?|'
    r'registration\s+date|bill\s+date|invoice\s+date|purchase\s+date|download\s+date|generated\s+on|\bmfg\b|'
    r'fitness(?:\s+valid)?\s+upto|fitness|regn\.?\s+upto|reg\.?\s+upto|tax\s+(?:valid\s+)?upto|'
    r'valid\s+(?:upto|till|to|until)|validity(?:\s*\([^)]*\))?|expiry(?:\s+date)?|due\s+date|disconnection(?:\s+date)?|pay\s+by|best\s+before|use\s+by|\bexp\b)',
    caseSensitive: false,
  );

  static _DateKind _classifyDateKind(String segment) {
    final s = segment.toLowerCase();
    final isDob = s.contains('dob') ||
        s.contains('date of birth') ||
        s.contains('birth date') ||
        s.contains('year of birth') ||
        RegExp(r'\byob\b').hasMatch(s) ||
        s.contains('d.o.b');
    if (isDob) return _DateKind.dob;

    // Check explicit start phrases first ("valid from", "issue date", "commencement", etc.)
    final isExplicitStart = s.contains('valid from') ||
        s.contains('regn date') ||
        s.contains('date of regn') ||
        s.contains('reg. date') ||
        s.contains('reg date') ||
        s.contains('date of registration') ||
        s.contains('registration date') ||
        s.contains('issue date') ||
        s.contains('date of issue') ||
        s.contains('issued on') ||
        s.contains('issued date') ||
        s.contains('first issue') ||
        RegExp(r'\bdoi\b').hasMatch(s) ||
        s.contains('commencement') ||
        s.contains('bill date') ||
        s.contains('invoice date') ||
        s.contains('purchase date') ||
        s.contains('download date') ||
        s.contains('generated on') ||
        s.contains('mfg');

    final isExpiry = s.contains('fitness') ||
        s.contains('regn upto') ||
        s.contains('reg. upto') ||
        s.contains('reg upto') ||
        s.contains('tax upto') ||
        s.contains('valid upto') ||
        s.contains('valid till') ||
        s.contains('valid to') ||
        s.contains('valid until') ||
        s.contains('validity') ||
        s.contains('expiry') ||
        s.contains('expires') ||
        s.contains('due') ||
        RegExp(r'\bexp\b').hasMatch(s) ||
        s.contains('disconnection') ||
        s.contains('pay by') ||
        s.contains('best before') ||
        s.contains('use by');

    if (isExplicitStart && !isExpiry) return _DateKind.start;
    if (isExpiry && !isExplicitStart) return _DateKind.expiry;
    if (isExplicitStart && isExpiry) {
      // Both keywords appear in one segment: pick whichever comes last (closest to the date)
      final lastStart = _lastKeywordOffset(s, [
        'valid from',
        'issue date',
        'date of issue',
        'doi',
        'regn date',
        'date of regn',
        'commencement',
        'bill date',
        'invoice date',
      ]);
      final lastExpiry = _lastKeywordOffset(s, [
        'validity',
        'valid upto',
        'valid till',
        'valid to',
        'valid until',
        'expiry',
        'due',
        'fitness',
        'regn upto',
      ]);
      return lastExpiry >= lastStart ? _DateKind.expiry : _DateKind.start;
    }

    if (s.contains('issue') || s.contains('start') || s.contains('from')) {
      return _DateKind.start;
    }
    return _DateKind.unknown;
  }

  static int _lastKeywordOffset(String text, List<String> keywords) {
    var best = -1;
    for (final kw in keywords) {
      final idx = text.lastIndexOf(kw);
      if (idx > best) best = idx;
    }
    return best;
  }

  static bool _hasKeywordConflict(String line) {
    final s = line.toLowerCase();
    return s.contains('issue') || s.contains('validity') || s.contains('valid');
  }

  static List<_DateKind> _extractOrderedLabelKinds(String line) {
    final kinds = <_DateKind>[];
    for (final m in _orderedLabelPattern.allMatches(line)) {
      final kind = _classifyDateKind(m.group(0)!);
      if (kind != _DateKind.unknown) {
        kinds.add(kind);
      }
    }
    return kinds;
  }

  static List<_DateToken> _extractLineDateMatches(String line) {
    final raw = <({int start, int end, DateTime date})>[];

    void addMatches(RegExp regex) {
      for (final m in regex.allMatches(line)) {
        final overlaps = raw.any(
          (existing) => !(m.end <= existing.start || m.start >= existing.end),
        );
        if (overlaps) continue;
        final text = m.group(1);
        if (text == null) continue;
        final parsed = _parseAnyDate(text);
        if (parsed != null) {
          raw.add((start: m.start, end: m.end, date: parsed));
        }
      }
    }

    addMatches(_textMonthDateRegex);
    addMatches(_numericDateRegex);
    addMatches(_monthYearDateRegex);

    raw.sort((a, b) => a.start.compareTo(b.start));
    return raw
        .map((e) => _DateToken(start: e.start, end: e.end, date: e.date))
        .toList();
  }

  static String? _findProviderName(List<String> lines, List<String> keywords) {
    for (final line in lines) {
      final lineLower = line.toLowerCase();
      // Skip action/navigation lines
      if (lineLower.contains('online') && lineLower.contains('payment')) {
        continue;
      }
      if (lineLower.contains('please click')) {
        continue;
      }
      if (lineLower.contains('details')) {
        continue;
      }

      for (final kw in keywords) {
        if (kw.length <= 3) {
          final regex = RegExp('\\b${RegExp.escape(kw)}\\b');
          if (regex.hasMatch(lineLower) && line.length <= 55) {
            return line.trim();
          }
        } else if (lineLower.contains(kw) && line.length <= 55) {
          return line.trim();
        }
      }
    }
    return null;
  }

  static DateTime? _parseAnyDate(String str) {
    final clean =
        str.trim().replaceAll(',', ' ').replaceAll(RegExp(r'\s+'), ' ');
    final formats = [
      'dd/MM/yyyy',
      'dd-MM-yyyy',
      'yyyy-MM-dd',
      'MM/dd/yyyy',
      'dd.MM.yyyy',
      'd/M/yyyy',
      'd-M-yyyy',
      'd.M.yyyy',
      'dd/MM/yy',
      'dd-MM-yy',
      'dd.MM.yy',
      'd/M/yy',
      'd-M-yy',
      'd.M.yy',
      'dd MMM yyyy',
      'dd-MMM-yyyy',
      'dd MMMM yyyy',
      'd MMM yyyy',
      'd MMMM yyyy',
      'dd MMM yy',
      'dd-MMM-yy',
      'd MMM yy',
      'MMM d yyyy',
      'MMMM d yyyy',
      'MM/yy',
      'MM/yyyy',
    ];

    for (final fmt in formats) {
      try {
        DateTime d = DateFormat(fmt, 'en_US').parseStrict(clean);
        // Correct 2-digit year (e.g. 26 -> 2026, 25 -> 2025)
        if (d.year < 100) {
          final currentYear = DateTime.now().year;
          final currentCentury = (currentYear ~/ 100) * 100;
          final adjustedYear = d.year <= 70
              ? currentCentury + d.year
              : currentCentury - 100 + d.year;
          d = DateTime(adjustedYear, d.month, d.day, d.hour, d.minute);
        }
        return d;
      } catch (_) {}
    }
    return null;
  }
}

enum _DateKind { dob, start, expiry, unknown }

class _DateToken {
  final int start;
  final int end;
  final DateTime date;

  const _DateToken({
    required this.start,
    required this.end,
    required this.date,
  });
}
