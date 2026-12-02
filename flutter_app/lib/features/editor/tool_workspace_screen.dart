import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/catalog/tool_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../processing/document_engine.dart';
import '../processing/image_engine.dart';
import '../processing/image_exporter.dart';
import '../processing/image_intelligence.dart';
import '../processing/image_recommendation_engine.dart';
import 'crop_editor_screen.dart';

class ToolWorkspaceScreen extends StatefulWidget {
  const ToolWorkspaceScreen({super.key, required this.tool});

  final ToolDescriptor tool;

  @override
  State<ToolWorkspaceScreen> createState() => _ToolWorkspaceScreenState();
}

class _ToolWorkspaceScreenState extends State<ToolWorkspaceScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _widthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _watermarkController =
      TextEditingController(text: 'NEXAUREN');

  Uint8List? _imageBytes;
  String? _sourcePath;
  List<Uint8List> _selectedImages = [];
  List<String> _paletteColors = [];
  String? _textResult;
  String _resultExtension = 'png';
  String _resultMimeType = 'image/png';
  int _frameThickness = 28;
  int _pixelBlock = 18;
  double _effectStrength = 0.55;
  double _watermarkOpacity = 0.72;
  String _watermarkPosition = 'bottomRight';
  String _socialPreset = 'square';
  String _targetColorKey = 'red';
  String _replacementColorKey = 'blue';
  int _cornerRadius = 48;
  int _replaceTolerance = 84;
  String _splashColorKey = 'red';
  int _splashTolerance = 80;
  double _splashStrength = 1;
  String _duotoneShadowKey = 'blue';
  String _duotoneHighlightKey = 'orange';
  double _duotoneStrength = 1;
  int _paletteColorCount = 8;
  int _splitRows = 3;
  int _splitColumns = 3;
  int _collageColumns = 2;
  int _collageGap = 18;
  int _collageCanvasSize = 1200;
  String _collageBackground = 'navy';
  String _collageFit = 'contain';
  int _maxDimension = 0;
  int _faceBlurStrength = 22;
  int _watermarkFontSize = 24;
  String _watermarkColor = 'white';
  String _resizeFormat = 'png';
  double _temperature = 0;
  double _tint = 0;
  Uint8List? _resultBytes;
  String? _fileName;
  String? _resultLabel;
  ImageDetails? _details;
  bool _loading = false;
  bool _processing = false;
  bool _lockAspect = true;
  int _quality = 88;
  int _quarterTurns = 1;
  bool _flipHorizontal = false;
  bool _flipVertical = false;
  double _brightness = 1;
  double _contrast = 1;
  double _saturation = 1;
  double _filterStrength = 0.5;
  String _format = 'jpeg';
  String _filter = 'grayscale';

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    _watermarkController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _loading = true);
    try {
      final file = await _picker.pickImage(source: source, requestFullMetadata: true);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) throw const FormatException('O ficheiro selecionado está vazio.');
      final details = await ImageEngine.inspect(bytes);
      if (!mounted) return;

      setState(() {
        _imageBytes = bytes;
        _sourcePath = file.path;
        _selectedImages = [bytes];
        _resultBytes = null;
        _resultLabel = null;
        _textResult = null;
        _paletteColors = [];
        _fileName = file.name;
        _details = details;
        _widthController.text = details.width.toString();
        _heightController.text = details.height.toString();
      });

      if (widget.tool.id == ToolId.crop) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => CropEditorScreen(originalBytes: bytes)),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickForTool() async {
    if (widget.tool.id == ToolId.collage ||
        widget.tool.id == ToolId.batch ||
        widget.tool.id == ToolId.imageToPdf) {
      await _pickMultipleImages();
    } else {
      await _pickImage(ImageSource.gallery);
    }
  }

  Future<void> _pickMultipleImages() async {
    setState(() => _loading = true);
    try {
      final files = await _picker.pickMultiImage();
      if (files.isEmpty) return;
      if (widget.tool.id == ToolId.collage && files.length < 2) {
        throw const FormatException('Escolhe pelo menos duas imagens para criar uma colagem.');
      }
      if (files.length > 30) {
        throw const FormatException('O limite de processamento em lote é 30 imagens para proteger a memória do dispositivo.');
      }
      final bytesList = <Uint8List>[];
      for (final file in files) {
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) bytesList.add(bytes);
      }
      if (bytesList.isEmpty) {
        throw const FormatException('Não foi possível ler as imagens selecionadas.');
      }
      final details = await ImageEngine.inspect(bytesList.first);
      if (!mounted) return;
      setState(() {
        _selectedImages = bytesList;
        _imageBytes = bytesList.first;
        _sourcePath = files.first.path;
        _fileName = '${files.length} imagens selecionadas';
        _details = details;
        _resultBytes = null;
        _resultLabel = null;
        _textResult = null;
        _paletteColors = [];
        _widthController.text = details.width.toString();
        _heightController.text = details.height.toString();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeWidth(String value) {
    if (!_lockAspect || _details == null) return;
    final width = int.tryParse(value);
    if (width == null || width < 1) return;
    final aspect = _details!.width / _details!.height;
    _heightController.text = (width / aspect).round().toString();
  }

  void _changeHeight(String value) {
    if (!_lockAspect || _details == null) return;
    final height = int.tryParse(value);
    if (height == null || height < 1) return;
    final aspect = _details!.width / _details!.height;
    _widthController.text = (height * aspect).round().toString();
  }

  Future<void> _runOperation() async {
    final input = _imageBytes;
    final details = _details;
    if ((input == null || details == null) && _selectedImages.isEmpty) return;
    if (_processing || _loading) return;

    setState(() {
      _processing = true;
      _resultBytes = null;
      _textResult = null;
      _paletteColors = [];
    });

    try {
      final toolId = widget.tool.id;

      if (toolId == ToolId.imageInfo || toolId == ToolId.metadata) {
        setState(() => _resultLabel = toolId == ToolId.imageInfo
            ? 'Informação técnica disponível abaixo.'
            : 'A exportação sem metadados cria uma cópia limpa em PNG.');
        if (toolId == ToolId.metadata && input != null) {
          final cleaned = await ImageEngine.stripMetadataToPng(input);
          await _saveImageOutput(cleaned, 'png', 'image/png', 'Cópia sem metadados');
        }
        return;
      }

      if (toolId == ToolId.autoEnhance && input != null) {
        final output = await ImageEngine.autoEnhance(input);
        await _saveImageOutput(output, 'png', 'image/png', 'Imagem melhorada automaticamente');
        return;
      }

      if (toolId == ToolId.palette && input != null) {
        final palette = await ImageEngine.extractPalette(
          input,
          colorCount: _paletteColorCount,
        );
        if (!mounted) return;
        setState(() {
          _paletteColors = palette;
          _resultLabel = 'Paleta extraída';
        });
        return;
      }

      if (toolId == ToolId.ocr) {
        final sourcePath = _sourcePath;
        if (sourcePath == null) {
          throw const FormatException('Escolhe novamente o ficheiro para executar o OCR.');
        }
        final recognized = await ImageIntelligence.recognizeText(sourcePath);
        if (!mounted) return;
        setState(() {
          _textResult = recognized.isEmpty
              ? 'Não foi encontrado texto legível nesta imagem.'
              : recognized;
          _resultLabel = 'Texto reconhecido';
        });
        return;
      }

      if (toolId == ToolId.base64 && input != null) {
        final encoded = base64Encode(input);
        await Clipboard.setData(ClipboardData(text: encoded));
        if (!mounted) return;
        setState(() {
          _textResult = encoded;
          _resultLabel = 'Base64 copiado para a área de transferência';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Base64 copiado.')),
        );
        return;
      }

      if (toolId == ToolId.batch) {
        final sourceImages = _selectedImages;
        if (sourceImages.isEmpty) {
          throw const FormatException('Seleciona várias imagens primeiro.');
        }
        final format = _format == 'webp'
            ? ImageOutputFormat.webp
            : ImageOutputFormat.jpeg;
        final outputs = await ImageEngine.batchCompress(
          sourceImages,
          quality: _quality,
          format: format,
          maxDimension: _maxDimension,
        );
        final extension = _extensionFor(format);
        final mime = _mimeFor(format);
        final stamp = DateTime.now().millisecondsSinceEpoch;
        for (var index = 0; index < outputs.length; index++) {
          await ImageExporter.saveToGallery(
            bytes: outputs[index],
            fileName: 'ImageTools_Batch_${stamp}_$index.$extension',
            mimeType: mime,
          );
        }
        if (!mounted) return;
        setState(() {
          _resultBytes = outputs.first;
          _resultLabel = '${outputs.length} imagens comprimidas e guardadas';
          _resultExtension = extension;
          _resultMimeType = mime;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${outputs.length} imagens processadas e guardadas.')),
        );
        return;
      }

      if (toolId == ToolId.collage) {
        final sourceImages = _selectedImages;
        if (sourceImages.length < 2) {
          throw const FormatException('Seleciona de 2 a 9 imagens para criar uma colagem.');
        }
        final output = await ImageEngine.createCollage(
          sourceImages,
          canvasSize: _collageCanvasSize,
          gap: _collageGap,
          columns: _collageColumns,
          background: _collageBackground,
          fitMode: _collageFit,
        );
        await _saveImageOutput(output, 'png', 'image/png', 'Colagem criada');
        return;
      }

      if (toolId == ToolId.splitImage) {
        if (input == null) throw const FormatException('Escolhe uma imagem primeiro.');
        final outputs = await ImageEngine.splitIntoGrid(
          input,
          rows: _splitRows,
          columns: _splitColumns,
        );
        final stamp = DateTime.now().millisecondsSinceEpoch;
        for (var index = 0; index < outputs.length; index++) {
          await ImageExporter.saveToGallery(
            bytes: outputs[index],
            fileName: 'ImageTools_Split_${stamp}_${index + 1}.png',
            mimeType: 'image/png',
          );
        }
        if (!mounted) return;
        setState(() {
          _resultBytes = outputs.first;
          _resultLabel = '${outputs.length} segmentos guardados na galeria';
          _resultExtension = 'png';
          _resultMimeType = 'image/png';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('A imagem foi dividida em ${outputs.length} partes.')),
        );
        return;
      }

      if (toolId == ToolId.faceBlur) {
        final sourcePath = _sourcePath;
        if (input == null || sourcePath == null) {
          throw const FormatException('Seleciona novamente a imagem antes de detetar rostos.');
        }
        final result = await ImageIntelligence.blurFaces(
          sourcePath,
          input,
          blurStrength: _faceBlurStrength.toDouble(),
        );
        if (result.faceCount == 0) {
          throw const FormatException('Não foram detetados rostos nesta imagem.');
        }
        await _saveImageOutput(
          result.bytes,
          'png',
          'image/png',
          '${result.faceCount} rostos desfocados',
        );
        return;
      }

      if (toolId == ToolId.imageToPdf) {
        if (input == null) throw const FormatException('Escolhe uma imagem primeiro.');
        final output = await DocumentEngine.imagesToPdf(_selectedImages);
        await _saveDocumentOutput(
          output,
          'ImageTools_${DateTime.now().millisecondsSinceEpoch}.pdf',
        );
        return;
      }

      if (input == null) {
        throw const FormatException('Escolhe uma imagem para começar.');
      }

      late final Uint8List output;
      late final String extension;
      late final String mimeType;
      late final String label;

      switch (toolId) {
        case ToolId.resize:
          final width = int.tryParse(_widthController.text.trim());
          final height = int.tryParse(_heightController.text.trim());
          if (width == null || height == null) {
            throw const FormatException('Introduz uma largura e altura válidas.');
          }
          final format = switch (_resizeFormat) {
            'jpeg' => ImageOutputFormat.jpeg,
            'webp' => ImageOutputFormat.webp,
            _ => ImageOutputFormat.png,
          };
          output = await ImageEngine.resize(
            input,
            width: width,
            height: height,
            format: format,
            quality: _quality,
          );
          extension = _extensionFor(format);
          mimeType = _mimeFor(format);
          label = 'Imagem redimensionada';
          break;

        case ToolId.compress:
          final format = _format == 'webp'
              ? ImageOutputFormat.webp
              : ImageOutputFormat.jpeg;
          output = await ImageEngine.compress(
            input,
            format: format,
            quality: _quality,
            maxDimension: _maxDimension,
          );
          extension = _extensionFor(format);
          mimeType = _mimeFor(format);
          final reduction = input.isEmpty
              ? 0.0
              : (input.length - output.length) / input.length * 100;
          label = reduction > 0
              ? 'Imagem reduzida em ${reduction.toStringAsFixed(1)}%'
              : 'Exportada sem redução adicional do tamanho';
          break;

        case ToolId.convert:
          final format = _outputFormat;
          output = await ImageEngine.convert(input, format: format, quality: _quality);
          extension = _extensionFor(format);
          mimeType = _mimeFor(format);
          label = 'Formato convertido';
          break;

        case ToolId.enhance:
        case ToolId.colorGrade:
          output = await ImageEngine.enhance(
            input,
            brightness: _brightness,
            contrast: _contrast,
            saturation: _saturation,
            temperature: _temperature,
            tint: _tint,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Imagem melhorada';
          break;

        case ToolId.grayscale:
          output = await ImageEngine.applyFilter(input, filter: 'grayscale', strength: 1);
          extension = 'png';
          mimeType = 'image/png';
          label = 'Imagem convertida para preto e branco';
          break;

        case ToolId.sepia:
          output = await ImageEngine.applyFilter(input, filter: 'sepia', strength: 1);
          extension = 'png';
          mimeType = 'image/png';
          label = 'Efeito sépia aplicado';
          break;

        case ToolId.negative:
          output = await ImageEngine.applyFilter(input, filter: 'negative', strength: 1);
          extension = 'png';
          mimeType = 'image/png';
          label = 'Cores invertidas';
          break;

        case ToolId.colorSplash:
          final color = _rgbFor(_splashColorKey);
          output = await ImageEngine.colorSplash(
            input,
            targetRed: color.$1,
            targetGreen: color.$2,
            targetBlue: color.$3,
            tolerance: _splashTolerance,
            strength: _splashStrength,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Cor seletiva aplicada';
          break;

        case ToolId.duotone:
          final shadows = _rgbFor(_duotoneShadowKey);
          final highlights = _rgbFor(_duotoneHighlightKey);
          output = await ImageEngine.duotone(
            input,
            shadowRed: shadows.$1,
            shadowGreen: shadows.$2,
            shadowBlue: shadows.$3,
            highlightRed: highlights.$1,
            highlightGreen: highlights.$2,
            highlightBlue: highlights.$3,
            strength: _duotoneStrength,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Duotone aplicado';
          break;

        case ToolId.filters:
          output = await ImageEngine.applyFilter(
            input,
            filter: _filter,
            strength: _filterStrength,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Efeito aplicado';
          break;

        case ToolId.blur:
          output = await ImageEngine.applyFilter(
            input,
            filter: 'blur',
            strength: _effectStrength,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Desfoque aplicado';
          break;

        case ToolId.sharpen:
          output = await ImageEngine.applyFilter(
            input,
            filter: 'sharpen',
            strength: _effectStrength,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Nitidez aplicada';
          break;

        case ToolId.rotate:
          output = await ImageEngine.rotate(
            input,
            quarterTurns: _quarterTurns,
            flipHorizontal: _flipHorizontal,
            flipVertical: _flipVertical,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Orientação atualizada';
          break;

        case ToolId.addText:
        case ToolId.watermark:
          output = await ImageEngine.addTextWatermark(
            input,
            text: _watermarkController.text,
            opacity: _watermarkOpacity,
            position: _watermarkPosition,
            fontSize: _watermarkFontSize,
            red: _textRgbFor(_watermarkColor).$1,
            green: _textRgbFor(_watermarkColor).$2,
            blue: _textRgbFor(_watermarkColor).$3,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Marca de água aplicada';
          break;

        case ToolId.replaceColor:
          final target = _rgbFor(_targetColorKey);
          final replacement = _rgbFor(_replacementColorKey);
          output = await ImageEngine.replaceColor(
            input,
            targetRed: target.$1,
            targetGreen: target.$2,
            targetBlue: target.$3,
            replacementRed: replacement.$1,
            replacementGreen: replacement.$2,
            replacementBlue: replacement.$3,
            tolerance: _replaceTolerance,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Cor substituída';
          break;

        case ToolId.border:
          output = await ImageEngine.addBorder(
            input,
            thickness: _frameThickness,
            red: _frameColor.$1,
            green: _frameColor.$2,
            blue: _frameColor.$3,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Moldura aplicada';
          break;

        case ToolId.roundCorners:
          output = await ImageEngine.roundCorners(
            input,
            radius: _cornerRadius,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Cantos arredondados';
          break;

        case ToolId.pixelate:
          output = await ImageEngine.pixelate(
            input,
            blockSize: _pixelBlock,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Efeito mosaico aplicado';
          break;

        case ToolId.sketch:
          output = await ImageEngine.sketch(input, strength: _effectStrength);
          extension = 'png';
          mimeType = 'image/png';
          label = 'Esboço a lápis criado';
          break;

        case ToolId.vignette:
          output = await ImageEngine.vignette(input, strength: _effectStrength);
          extension = 'png';
          mimeType = 'image/png';
          label = 'Vinheta aplicada';
          break;

        case ToolId.outline:
          output = await ImageEngine.outline(input, strength: _effectStrength);
          extension = 'png';
          mimeType = 'image/png';
          label = 'Contornos extraídos';
          break;

        case ToolId.socialPresets:
          final size = _socialDimensions;
          output = await ImageEngine.fitSocialPreset(
            input,
            width: size.$1,
            height: size.$2,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Formato social preparado';
          break;

        case ToolId.documentScan:
          final gray = await ImageEngine.applyFilter(
            input,
            filter: 'grayscale',
            strength: 1,
          );
          output = await ImageEngine.enhance(
            gray,
            brightness: 1.08,
            contrast: 1.35,
            saturation: 0,
          );
          extension = 'png';
          mimeType = 'image/png';
          label = 'Documento realçado';
          break;

        default:
          throw StateError('Esta ferramenta ainda não foi ativada.');
      }

      await _saveImageOutput(output, extension, mimeType, label);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _saveImageOutput(
    Uint8List output,
    String extension,
    String mimeType,
    String label,
  ) async {
    await ImageExporter.saveToGallery(
      bytes: output,
      fileName: 'ImageTools_${widget.tool.id.name}_${DateTime.now().millisecondsSinceEpoch}.$extension',
      mimeType: mimeType,
    );
    if (!mounted) return;
    setState(() {
      _resultBytes = output;
      _resultLabel = label;
      _resultExtension = extension;
      _resultMimeType = mimeType;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label • ${_formatBytes(output.length)} • guardada na galeria',
        ),
      ),
    );
  }

  Future<void> _saveDocumentOutput(Uint8List output, String fileName) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            output,
            mimeType: 'application/pdf',
          ),
        ],
        fileNameOverrides: [fileName],
        title: 'Partilhar documento PDF',
        text: 'PDF criado com Image Tools.',
      ),
    );
    if (!mounted) return;
    setState(() {
      _resultBytes = output;
      _resultLabel = 'PDF pronto para partilhar (${_formatBytes(output.length)})';
      _resultExtension = 'pdf';
      _resultMimeType = 'application/pdf';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.status == ShareResultStatus.unavailable
              ? 'PDF criado. Usa o botão de partilha para o enviar.'
              : 'PDF criado e partilhado.',
        ),
      ),
    );
  }

  Future<void> _shareResult() async {
    final bytes = _resultBytes;
    if (bytes == null) return;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: _resultMimeType,
            ),
          ],
          fileNameOverrides: [
            'ImageTools_${widget.tool.id.name}_result.$_resultExtension',
          ],
          title: 'Partilhar resultado do Image Tools',
          text: 'Editado com Image Tools.',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao partilhar: $error')),
      );
    }
  }

  Future<void> _shareTextResult() async {
    final text = _textResult;
    if (text == null || text.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        title: 'Partilhar resultado do Image Tools',
      ),
    );
  }

  (int, int, int) get _frameColor => switch (_format) {
        'black' => (18, 20, 28),
        'blue' => (22, 140, 255),
        'violet' => (139, 92, 246),
        _ => (255, 255, 255),
      };

  (int, int) get _socialDimensions => switch (_socialPreset) {
        'story' => (1080, 1920),
        'landscape' => (1200, 628),
        'video' => (1280, 720),
        'profile' => (1080, 1080),
        _ => (1080, 1080),
      };

  ImageOutputFormat get _outputFormat {
    switch (_format) {
      case 'png':
        return ImageOutputFormat.png;
      case 'webp':
        return ImageOutputFormat.webp;
      default:
        return ImageOutputFormat.jpeg;
    }
  }

  String _extensionFor(ImageOutputFormat format) => switch (format) {
        ImageOutputFormat.jpeg => 'jpg',
        ImageOutputFormat.png => 'png',
        ImageOutputFormat.webp => 'webp',
      };

  String _mimeFor(ImageOutputFormat format) => switch (format) {
        ImageOutputFormat.jpeg => 'image/jpeg',
        ImageOutputFormat.png => 'image/png',
        ImageOutputFormat.webp => 'image/webp',
      };

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tool.title),
        actions: [
          if (_imageBytes != null)
            IconButton(
              tooltip: 'Escolher outra imagem',
              onPressed: _loading || _processing ? null : () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.swap_horiz_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _toolHeader(context),
          const SizedBox(height: 18),
          if (_imageBytes == null) ...[
            _emptyImageCard(context),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading ? null : _pickForTool,
              icon: _loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.photo_library_outlined),
              label: Text(
                _loading
                    ? 'A abrir a galeria…'
                    : (widget.tool.id == ToolId.collage ||
                        widget.tool.id == ToolId.batch ||
                        widget.tool.id == ToolId.imageToPdf
                        ? 'Selecionar várias imagens'
                        : 'Selecionar da galeria'),
              ),
            ),
            if (widget.tool.id != ToolId.collage &&
                widget.tool.id != ToolId.batch &&
                widget.tool.id != ToolId.imageToPdf) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _loading ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Tirar fotografia'),
              ),
            ],
            if (_selectedImages.length > 1) ...[
              const SizedBox(height: 10),
              Text(
                '${_selectedImages.length} imagens selecionadas',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ] else ...[
            _sourcePreview(context),
            const SizedBox(height: 14),
            if (_details != null) _recommendationPanel(context),
            const SizedBox(height: 14),
            _operationControls(context),
            const SizedBox(height: 18),
            if (widget.tool.id != ToolId.imageInfo && widget.tool.id != ToolId.crop) FilledButton.icon(
              onPressed: _processing ? null : _runOperation,
              icon: _processing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.bolt_rounded),
              label: Text(_processing ? 'A processar no dispositivo…' : _actionLabel),
            ),
            if (_paletteColors.isNotEmpty) ...[
              const SizedBox(height: 14),
              _palettePreview(context),
            ],
            if (_textResult != null) ...[
              const SizedBox(height: 14),
              _textResultPanel(context),
            ],
            if (_resultBytes != null) ...[
              const SizedBox(height: 18),
              _resultPreview(context),
            ],
          ],
        ],
      ),
    );
  }

  String get _actionLabel => switch (widget.tool.id) {
        ToolId.resize => 'Redimensionar e guardar',
        ToolId.compress => 'Comprimir e guardar',
        ToolId.convert => 'Converter e guardar',
        ToolId.enhance => 'Ajustar e guardar',
        ToolId.colorGrade => 'Aplicar temperatura e tonalidade',
        ToolId.autoEnhance => 'Melhorar automaticamente',

        ToolId.filters => 'Aplicar efeito e guardar',
        ToolId.grayscale => 'Converter para preto e branco',
        ToolId.sepia => 'Aplicar efeito sépia',
        ToolId.negative => 'Inverter cores',
        ToolId.colorSplash => 'Aplicar cor seletiva',
        ToolId.duotone => 'Aplicar duotone',
        ToolId.rotate => 'Rodar e guardar',
        ToolId.addText => 'Adicionar texto e guardar',
        ToolId.watermark => 'Aplicar marca de água e guardar',
        ToolId.border => 'Adicionar moldura e guardar',
        ToolId.roundCorners => 'Arredondar cantos e guardar',
        ToolId.replaceColor => 'Substituir cor e guardar',
        ToolId.pixelate => 'Pixelizar e guardar',
        ToolId.sketch => 'Criar esboço e guardar',
        ToolId.vignette => 'Aplicar vinheta e guardar',
        ToolId.outline => 'Extrair contornos e guardar',
        ToolId.socialPresets => 'Preparar formato social e guardar',
        ToolId.blur => 'Aplicar desfoque e guardar',
        ToolId.sharpen => 'Melhorar nitidez e guardar',
        ToolId.collage => 'Criar colagem e guardar',
        ToolId.batch => 'Comprimir e guardar todas',
        ToolId.imageToPdf => 'Criar PDF e partilhar',
        ToolId.faceBlur => 'Desfocar rostos e guardar',
        ToolId.ocr => 'Extrair texto',
        ToolId.palette => 'Extrair paleta de cores',
        ToolId.base64 => 'Gerar e copiar Base64',
        ToolId.metadata => 'Criar cópia sem metadados',
        ToolId.splitImage => 'Dividir em ${_splitRows * _splitColumns} imagens',
        ToolId.documentScan => 'Melhorar documento',
        _ => 'Executar ferramenta',
      };

  Widget _toolHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: LinearGradient(
          colors: [widget.tool.color, widget.tool.color.withValues(alpha: 0.55), const Color(0xFF111C46)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Icon(widget.tool.icon, color: Colors.white, size: 34),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.tool.title, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(widget.tool.subtitle, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 7),
                const Text('Processamento local', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (widget.tool.premium)
            const Icon(Icons.workspace_premium, color: Color(0xFFFFD54F), size: 26),
        ],
      ),
    );
  }

  Widget _emptyImageCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 230,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined, size: 54, color: colors.primary),
          const SizedBox(height: 12),
          const Text('Escolha uma imagem para começar', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('O ficheiro permanece no seu dispositivo.', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _sourcePreview(BuildContext context) {
    final details = _details!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Image.memory(_imageBytes!, height: 250, width: double.infinity, fit: BoxFit.contain, cacheWidth: 1400),
          ),
          const SizedBox(height: 12),
          Text(_fileName ?? 'Imagem selecionada', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('${details.width} × ${details.height} px  •  ${details.format}  •  ${_formatBytes(details.bytes)}',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _operationControls(BuildContext context) {
    switch (widget.tool.id) {
      case ToolId.resize:
        return _resizeControls(context);
      case ToolId.compress:
        return _compressControls(context);
      case ToolId.convert:
        return _convertControls(context);
      case ToolId.enhance:
      case ToolId.colorGrade:
        return _enhanceControls(context);
      case ToolId.filters:
        return _filterControls(context);
      case ToolId.grayscale:
        return _messagePanel(
          'Preto e branco',
          'Converte a imagem para tons de cinzento, mantendo a resolução original.',
        );
      case ToolId.sepia:
        return _messagePanel(
          'Efeito sépia',
          'Aplica uma tonalidade castanha clássica sem alterar as dimensões da imagem.',
        );
      case ToolId.negative:
        return _messagePanel(
          'Negativo',
          'Inverte os canais de cor para criar um efeito negativo fotográfico.',
        );
      case ToolId.colorSplash:
        return _colorSplashControls(context);
      case ToolId.duotone:
        return _duotoneControls(context);
      case ToolId.rotate:
        return _rotateControls(context);
      case ToolId.blur:
      case ToolId.sharpen:
      case ToolId.sketch:
      case ToolId.vignette:
      case ToolId.outline:
        return _effectControls(context);
      case ToolId.addText:
      case ToolId.watermark:
        return _watermarkControls(context);
      case ToolId.border:
        return _borderControls(context);
      case ToolId.roundCorners:
        return _roundedCornerControls(context);
      case ToolId.replaceColor:
        return _colorReplacementControls(context);
      case ToolId.pixelate:
        return _pixelateControls(context);
      case ToolId.splitImage:
        return _splitControls(context);
      case ToolId.faceBlur:
        return _faceBlurControls(context);
      case ToolId.palette:
        return _paletteControls(context);
      case ToolId.autoEnhance:
        return _messagePanel(
          'Melhoria automática',
          'Analisa a luminosidade média e aplica correção equilibrada de brilho, contraste e saturação. O original fica preservado.',
        );
      case ToolId.socialPresets:
        return _socialControls(context);
      case ToolId.collage:
      case ToolId.batch:
        return _multiImageControls(context);
      case ToolId.imageInfo:
      case ToolId.metadata:
        return _infoControls(context);
      case ToolId.ocr:
        return _messagePanel(
          'Reconhecimento de texto',
          'O OCR corre no dispositivo através do Google ML Kit. A primeira utilização pode precisar de transferir o modelo.',
        );
      case ToolId.imageToPdf:
        return _messagePanel(
          'Imagem para PDF',
          'Cria um PDF de uma ou várias imagens. O ficheiro abre o menu de partilha do Android.',
        );
      case ToolId.base64:
        return _messagePanel(
          'Imagem para Base64',
          'Converte os bytes da imagem para Base64 e copia o resultado para a área de transferência.',
        );
      case ToolId.documentScan:
        return _messagePanel(
          'Digitalizar documento',
          'Aplica tons de cinzento, brilho e contraste para aumentar a legibilidade do papel.',
        );
      case ToolId.crop:
        return _messagePanel(
          'Editor de recorte',
          'O editor de recorte abre automaticamente quando selecionas a imagem.',
        );
    }
  }

  Widget _panel(BuildContext context, String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _resizeControls(BuildContext context) {
    return _panel(
      context,
      'Dimensões de saída',
      Column(
        children: [
          Row(
            children: [
              Expanded(child: _dimensionField('Largura (px)', _widthController, _changeWidth)),
              const SizedBox(width: 12),
              Expanded(child: _dimensionField('Altura (px)', _heightController, _changeHeight)),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _lockAspect,
            onChanged: (value) => setState(() => _lockAspect = value),
            title: const Text('Manter proporção original'),
          ),
          const SizedBox(height: 12),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Formato de saída', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          Wrap(
            spacing: 8,
            children: ['png', 'jpeg', 'webp'].map((format) => ChoiceChip(
              label: Text(format.toUpperCase()),
              selected: _resizeFormat == format,
              onSelected: (_) => setState(() => _resizeFormat = format),
            )).toList(),
          ),
          if (_resizeFormat != 'png') ...[
            const SizedBox(height: 8),
            Text('Qualidade: $_quality%'),
            Slider(
              value: _quality.toDouble(),
              min: 10,
              max: 100,
              divisions: 18,
              onChanged: (value) => setState(() => _quality = value.round()),
            ),
          ],
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final preset in [(720, '720 px'), (1080, '1080 px'), (1440, '1440 px'), (2048, '2048 px')])
                ActionChip(
                  label: Text(preset.$2),
                  onPressed: () {
                    final details = _details;
                    if (details == null) return;
                    final scale = preset.$1 / math.max(details.width, details.height);
                    setState(() {
                      _widthController.text = (details.width * scale).round().toString();
                      _heightController.text = (details.height * scale).round().toString();
                      _lockAspect = true;
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text('A imagem original não será alterada. Escolhe um tamanho ou introduz dimensões personalizadas.',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _dimensionField(String label, TextEditingController controller, ValueChanged<String> onChanged) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, suffixText: 'px'),
    );
  }

  Widget _compressControls(BuildContext context) {
    return _panel(
      context,
      'Qualidade e formato',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _formatChips(['jpeg', 'webp']),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(child: Text('Qualidade', style: TextStyle(fontWeight: FontWeight.w700))),
              Text('$_quality%', style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.cyan)),
            ],
          ),
          Slider(
            value: _quality.toDouble(),
            min: 10,
            max: 100,
            divisions: 18,
            label: '$_quality%',
            onChanged: (value) => setState(() => _quality = value.round()),
          ),
          const SizedBox(height: 6),
          const Text('Limite do lado maior', style: TextStyle(fontWeight: FontWeight.w700)),
          Wrap(
            spacing: 7,
            children: [
              (0, 'Original'),
              (2560, '2.560 px'),
              (1920, '1.920 px'),
              (1280, '1.280 px'),
            ].map((option) => ChoiceChip(
              label: Text(option.$2),
              selected: _maxDimension == option.$1,
              onSelected: (_) => setState(() => _maxDimension = option.$1),
            )).toList(),
          ),
          Text('Qualidade mais baixa e um limite de dimensão menor geram ficheiros mais pequenos. JPEG/WebP usam compressão com perdas.',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _convertControls(BuildContext context) {
    return _panel(
      context,
      'Formato de exportação',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _formatChips(['jpeg', 'png', 'webp']),
          if (_format != 'png') ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: Text('Qualidade', style: TextStyle(fontWeight: FontWeight.w700))),
                Text('$_quality%', style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.cyan)),
              ],
            ),
            Slider(
              value: _quality.toDouble(),
              min: 10,
              max: 100,
              divisions: 18,
              label: '$_quality%',
              onChanged: (value) => setState(() => _quality = value.round()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _formatChips(List<String> formats) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: formats.map((format) {
        final selected = _format == format;
        return ChoiceChip(
          label: Text(format.toUpperCase()),
          selected: selected,
          onSelected: (_) => setState(() => _format = format),
        );
      }).toList(),
    );
  }

  Widget _collageBackgroundChips() {
    const options = {
      'navy': 'Azul escuro',
      'white': 'Branco',
      'black': 'Preto',
      'transparent': 'Transparente',
    };
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: options.entries.map((option) => ChoiceChip(
        label: Text(option.value),
        selected: _collageBackground == option.key,
        onSelected: (_) => setState(() => _collageBackground = option.key),
      )).toList(),
    );
  }

  Widget _watermarkColorChips() {
    const options = {
      'white': 'Branco',
      'black': 'Preto',
      'blue': 'Azul',
      'violet': 'Violeta',
    };
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: options.entries.map((option) => ChoiceChip(
        label: Text(option.value),
        selected: _watermarkColor == option.key,
        onSelected: (_) => setState(() => _watermarkColor = option.key),
      )).toList(),
    );
  }

  Widget _enhanceControls(BuildContext context) {
    return _panel(
      context,
      'Ajustes da imagem',
      Column(
        children: [
          _adjustmentSlider('Brilho', _brightness, (value) => setState(() => _brightness = value)),
          _adjustmentSlider('Contraste', _contrast, (value) => setState(() => _contrast = value)),
          _adjustmentSlider('Saturação', _saturation, (value) => setState(() => _saturation = value)),
          _adjustmentSlider('Temperatura', _temperature, (value) => setState(() => _temperature = value), min: -100, max: 100),
          _adjustmentSlider('Matiz verde/magenta', _tint, (value) => setState(() => _tint = value), min: -100, max: 100),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() {
                _brightness = 1;
                _contrast = 1;
                _saturation = 1;
                _temperature = 0;
                _tint = 0;
              }),
              child: const Text('Repor ajustes'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _adjustmentSlider(
    String label,
    double value,
    ValueChanged<double> onChanged, {
    double min = 0,
    double max = 2,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
            Text(value.toStringAsFixed(1)),
          ],
        ),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: 40,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _rotateControls(BuildContext context) {
    return _panel(
      context,
      'Orientação da imagem',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Escolhe o ângulo de rotação e, se necessário, espelha a imagem.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final turns in [1, 2, 3])
                ChoiceChip(
                  label: Text('${turns * 90}°'),
                  selected: _quarterTurns == turns,
                  onSelected: (_) => setState(() => _quarterTurns = turns),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Espelhar horizontalmente'),
            value: _flipHorizontal,
            onChanged: (value) =>
                setState(() => _flipHorizontal = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Espelhar verticalmente'),
            value: _flipVertical,
            onChanged: (value) => setState(() => _flipVertical = value),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _quarterTurns = 0;
                _flipHorizontal = false;
                _flipVertical = false;
              }),
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Repor orientação'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterControls(BuildContext context) {
    const filters = {
      'grayscale': 'Preto e branco',
      'sepia': 'Sépia',
      'negative': 'Negativo',
      'bright': 'Brilho',
      'contrast': 'Contraste',
      'saturate': 'Vivo',
      'blur': 'Desfoque',
      'sharpen': 'Nitidez',
      'warm': 'Quente',
      'cool': 'Frio',
      'vintage': 'Vintage',
      'fade': 'Desvanecido',
      'noir': 'Noir',
      'cinematic': 'Cinematográfico',
      'pastel': 'Pastel',
      'solarize': 'Solarização',
      'posterize': 'Posterizar',
    };
    return _panel(
      context,
      'Filtros e efeitos',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: filters.entries.map((entry) => ChoiceChip(
              label: Text(entry.value),
              selected: _filter == entry.key,
              onSelected: (_) => setState(() => _filter = entry.key),
            )).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: Text('Intensidade', style: TextStyle(fontWeight: FontWeight.w700))),
              Text('${(_filterStrength * 100).round()}%'),
            ],
          ),
          Slider(
            value: _filterStrength,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: (value) => setState(() => _filterStrength = value),
          ),
        ],
      ),
    );
  }


  Widget _colorSplashControls(BuildContext context) {
    const colors = ['red', 'orange', 'yellow', 'green', 'cyan', 'blue', 'violet'];
    return _panel(
      context,
      'Cor a preservar',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: colors.map((key) {
              final color = _rgbFor(key);
              return ChoiceChip(
                label: Text(key.toUpperCase()),
                selected: _splashColorKey == key,
                avatar: CircleAvatar(
                  backgroundColor: Color.fromARGB(255, color.$1, color.$2, color.$3),
                  radius: 7,
                ),
                onSelected: (_) => setState(() => _splashColorKey = key),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text('Tolerância: $_splashTolerance'),
          Slider(
            value: _splashTolerance.toDouble(),
            min: 15,
            max: 180,
            divisions: 33,
            onChanged: (value) => setState(() => _splashTolerance = value.round()),
          ),
          Text(
            'Controla a quantidade de tons semelhantes que mantêm a cor.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text('Força do efeito: ${(_splashStrength * 100).round()}%'),
          Slider(
            value: _splashStrength,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: (value) => setState(() => _splashStrength = value),
          ),
        ],
      ),
    );
  }

  Widget _duotoneControls(BuildContext context) {
    const colors = ['black', 'blue', 'violet', 'cyan', 'red', 'orange', 'yellow', 'white'];

    Widget colorSelector(String title, String selected, ValueChanged<String> onSelected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: colors.map((key) {
              final color = _rgbFor(key);
              return ChoiceChip(
                label: Text(key.toUpperCase()),
                selected: selected == key,
                avatar: CircleAvatar(
                  backgroundColor: Color.fromARGB(255, color.$1, color.$2, color.$3),
                  radius: 7,
                ),
                onSelected: (_) => onSelected(key),
              );
            }).toList(),
          ),
        ],
      );
    }

    return _panel(
      context,
      'Mapa de duas cores',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          colorSelector(
            'Cor das sombras',
            _duotoneShadowKey,
            (value) => setState(() => _duotoneShadowKey = value),
          ),
          const SizedBox(height: 14),
          colorSelector(
            'Cor das luzes',
            _duotoneHighlightKey,
            (value) => setState(() => _duotoneHighlightKey = value),
          ),
          const SizedBox(height: 12),
          Text('Intensidade: ${(_duotoneStrength * 100).round()}%'),
          Slider(
            value: _duotoneStrength,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: (value) => setState(() => _duotoneStrength = value),
          ),
        ],
      ),
    );
  }

  Widget _effectControls(BuildContext context) {
    final effectTitle = switch (widget.tool.id) {
      ToolId.blur => 'Intensidade do desfoque',
      ToolId.sharpen => 'Nível de nitidez',
      ToolId.sketch => 'Intensidade do esboço',
      ToolId.vignette => 'Intensidade da vinheta',
      _ => 'Realce dos contornos',
    };
    final effectHelp = switch (widget.tool.id) {
      ToolId.blur => 'Desfoca progressivamente para suavizar detalhes.',
      ToolId.sharpen => 'Realça os contornos para destacar detalhes.',
      ToolId.sketch => 'Controla a força do efeito de desenho a lápis.',
      ToolId.vignette => 'Controla o escurecimento suave das margens.',
      _ => 'Controla a definição das linhas extraídas da imagem.',
    };
    return _panel(
      context,
      effectTitle,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${(_effectStrength * 100).round()}%'),
          Slider(
            value: _effectStrength,
            min: 0.1,
            max: 1,
            divisions: 18,
            onChanged: (value) => setState(() => _effectStrength = value),
          ),
          Text(
            effectHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _watermarkControls(BuildContext context) {
    return _panel(
      context,
      widget.tool.id == ToolId.addText ? 'Texto sobre a imagem' : 'Marca de água',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _watermarkController,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Texto',
              hintText: 'Escreve o texto a inserir',
            ),
          ),
          const SizedBox(height: 8),
          const Text('Tamanho do texto'),
          Wrap(
            spacing: 8,
            children: [
              for (final size in [24, 48])
                ChoiceChip(
                  label: Text(size == 24 ? 'Normal' : 'Grande'),
                  selected: _watermarkFontSize == size,
                  onSelected: (_) => setState(() => _watermarkFontSize = size),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Cor do texto'),
          _watermarkColorChips(),
          const SizedBox(height: 8),
          Text('Opacidade: ${(_watermarkOpacity * 100).round()}%'),
          Slider(
            value: _watermarkOpacity,
            min: 0.12,
            max: 1,
            onChanged: (value) => setState(() => _watermarkOpacity = value),
          ),
          const Text('Posição'),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final option in [
                'topLeft',
                'topRight',
                'center',
                'bottomLeft',
                'bottomRight',
              ])
                ChoiceChip(
                  label: Text(
                    switch (option) {
                      'topLeft' => 'Superior esquerda',
                      'topRight' => 'Superior direita',
                      'center' => 'Centro',
                      'bottomLeft' => 'Inferior esquerda',
                      _ => 'Inferior direita',
                    },
                  ),
                  selected: _watermarkPosition == option,
                  onSelected: (_) =>
                      setState(() => _watermarkPosition = option),
                ),
            ],
          ),
        ],
      ),
    );
  }

  (int, int, int) _textRgbFor(String key) => switch (key) {
        'black' => (15, 23, 42),
        'blue' => (37, 99, 235),
        'violet' => (139, 92, 246),
        _ => (255, 255, 255),
      };

  Widget _borderControls(BuildContext context) {
    return _panel(
      context,
      'Moldura da imagem',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Espessura: $_frameThickness px'),
          Slider(
            value: _frameThickness.toDouble(),
            min: 2,
            max: 120,
            divisions: 59,
            onChanged: (value) =>
                setState(() => _frameThickness = value.round()),
          ),
          const Text('Cor da moldura'),
          _formatChips(['white', 'black', 'blue', 'violet']),
        ],
      ),
    );
  }

  (int, int, int) _rgbFor(String key) => switch (key) {
        'red' => (230, 45, 65),
        'orange' => (249, 115, 22),
        'yellow' => (250, 204, 21),
        'green' => (22, 163, 74),
        'cyan' => (6, 182, 212),
        'blue' => (37, 99, 235),
        'violet' => (139, 92, 246),
        'black' => (15, 23, 42),
        'white' => (255, 255, 255),
        _ => (230, 45, 65),
      };

  Widget _colorReplacementControls(BuildContext context) {
    const colors = ['red', 'orange', 'yellow', 'green', 'cyan', 'blue', 'violet', 'black', 'white'];
    return _panel(
      context,
      'Substituição seletiva de cor',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cor que será encontrada'),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: colors.map((key) {
              final color = _rgbFor(key);
              return ChoiceChip(
                label: Text(key.toUpperCase()),
                selected: _targetColorKey == key,
                avatar: CircleAvatar(
                  backgroundColor: Color.fromARGB(255, color.$1, color.$2, color.$3),
                  radius: 7,
                ),
                onSelected: (_) => setState(() => _targetColorKey = key),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const Text('Nova cor'),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: colors.map((key) {
              final color = _rgbFor(key);
              return ChoiceChip(
                label: Text(key.toUpperCase()),
                selected: _replacementColorKey == key,
                avatar: CircleAvatar(
                  backgroundColor: Color.fromARGB(255, color.$1, color.$2, color.$3),
                  radius: 7,
                ),
                onSelected: (_) => setState(() => _replacementColorKey = key),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Text('Tolerância: $_replaceTolerance / 441'),
          Slider(
            value: _replaceTolerance.toDouble(),
            min: 1,
            max: 220,
            divisions: 44,
            onChanged: (value) => setState(() => _replaceTolerance = value.round()),
          ),
          Text(
            'A tolerância maior inclui mais tons semelhantes à cor escolhida.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _roundedCornerControls(BuildContext context) {
    return _panel(
      context,
      'Cantos arredondados',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Raio: $_cornerRadius px'),
          Slider(
            value: _cornerRadius.toDouble(),
            min: 4,
            max: 240,
            divisions: 59,
            onChanged: (value) => setState(() => _cornerRadius = value.round()),
          ),
          const Text(
            'O resultado é exportado em PNG com transparência nos quatro cantos.',
          ),
        ],
      ),
    );
  }

  Widget _pixelateControls(BuildContext context) {
    return _panel(
      context,
      'Efeito mosaico',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tamanho dos blocos: $_pixelBlock px'),
          Slider(
            value: _pixelBlock.toDouble(),
            min: 3,
            max: 96,
            divisions: 31,
            onChanged: (value) => setState(() => _pixelBlock = value.round()),
          ),
        ],
      ),
    );
  }

  Widget _socialControls(BuildContext context) {
    const choices = {
      'square': 'Quadrado 1:1',
      'story': 'Story 9:16',
      'landscape': 'Publicação 1.91:1',
      'video': 'Vídeo 16:9',
      'profile': 'Perfil 1:1',
    };
    return _panel(
      context,
      'Tamanho para redes sociais',
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: choices.entries.map((entry) {
          return ChoiceChip(
            label: Text(entry.value),
            selected: _socialPreset == entry.key,
            onSelected: (_) => setState(() => _socialPreset = entry.key),
          );
        }).toList(),
      ),
    );
  }

  Widget _multiImageControls(BuildContext context) {
    final isCollage = widget.tool.id == ToolId.collage;
    return _panel(
      context,
      isCollage ? 'Composição da colagem' : 'Compressão em lote',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_selectedImages.length} imagem(ns) selecionada(s)',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (isCollage) ...[
            const Text('Número de colunas'),
            Wrap(
              spacing: 7,
              children: [1, 2, 3].map((columns) => ChoiceChip(
                label: Text('$columns'),
                selected: _collageColumns == columns,
                onSelected: (_) => setState(() => _collageColumns = columns),
              )).toList(),
            ),
            Text('Espaçamento: $_collageGap px'),
            Slider(
              value: _collageGap.toDouble(),
              min: 0,
              max: 48,
              divisions: 12,
              onChanged: (value) => setState(() => _collageGap = value.round()),
            ),
            const Text('Resolução do painel'),
            Wrap(
              spacing: 7,
              children: [900, 1200, 1800, 2400].map((size) => ChoiceChip(
                label: Text('$size px'),
                selected: _collageCanvasSize == size,
                onSelected: (_) => setState(() => _collageCanvasSize = size),
              )).toList(),
            ),
            const SizedBox(height: 8),
            const Text('Preenchimento da imagem'),
            Wrap(
              spacing: 7,
              children: [
                ChoiceChip(
                  label: const Text('Mostrar inteira'),
                  selected: _collageFit == 'contain',
                  onSelected: (_) => setState(() => _collageFit = 'contain'),
                ),
                ChoiceChip(
                  label: const Text('Preencher cartão'),
                  selected: _collageFit == 'cover',
                  onSelected: (_) => setState(() => _collageFit = 'cover'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('Fundo da colagem'),
            _collageBackgroundChips(),
          ] else ...[
            _formatChips(['jpeg', 'webp']),
            const SizedBox(height: 10),
            Text('Qualidade: $_quality%'),
            Slider(
              value: _quality.toDouble(),
              min: 10,
              max: 100,
              divisions: 18,
              onChanged: (value) => setState(() => _quality = value.round()),
            ),
            const Text('Limite do lado maior'),
            Wrap(
              spacing: 7,
              children: [
                (0, 'Original'),
                (2560, '2.560 px'),
                (1920, '1.920 px'),
                (1280, '1.280 px'),
              ].map((option) => ChoiceChip(
                label: Text(option.$2),
                selected: _maxDimension == option.$1,
                onSelected: (_) => setState(() => _maxDimension = option.$1),
              )).toList(),
            ),
          ],
          TextButton.icon(
            onPressed: _loading || _processing ? null : _pickMultipleImages,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Escolher imagens'),
          ),
        ],
      ),
    );
  }

  Widget _splitControls(BuildContext context) {
    return _panel(
      context,
      'Grelha de divisão',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Linhas'),
          Wrap(
            spacing: 8,
            children: [2, 3, 4].map((value) => ChoiceChip(
              label: Text('$value'),
              selected: _splitRows == value,
              onSelected: (_) => setState(() => _splitRows = value),
            )).toList(),
          ),
          const SizedBox(height: 8),
          const Text('Colunas'),
          Wrap(
            spacing: 8,
            children: [2, 3, 4].map((value) => ChoiceChip(
              label: Text('$value'),
              selected: _splitColumns == value,
              onSelected: (_) => setState(() => _splitColumns = value),
            )).toList(),
          ),
          const SizedBox(height: 8),
          Text('Serão criadas ${_splitRows * _splitColumns} imagens.'),
        ],
      ),
    );
  }

  Widget _faceBlurControls(BuildContext context) {
    return _panel(
      context,
      'Proteção de privacidade',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Intensidade do desfoque: $_faceBlurStrength'),
          Slider(
            value: _faceBlurStrength.toDouble(),
            min: 4,
            max: 40,
            divisions: 18,
            onChanged: (value) => setState(() => _faceBlurStrength = value.round()),
          ),
          const Text('Todos os rostos detetados serão desfocados antes de guardar uma cópia.'),
        ],
      ),
    );
  }

  Widget _paletteControls(BuildContext context) {
    return _panel(
      context,
      'Extração de paleta',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Número de cores: $_paletteColorCount'),
          Slider(
            value: _paletteColorCount.toDouble(),
            min: 3,
            max: 10,
            divisions: 7,
            onChanged: (value) => setState(() => _paletteColorCount = value.round()),
          ),
          const Text('Toca numa cor do resultado para copiar o código HEX.'),
        ],
      ),
    );
  }

  Widget _messagePanel(String title, String message) {
    return _panel(
      context,
      title,
      Text(message, style: Theme.of(context).textTheme.bodyMedium),
    );
  }

  Widget _recommendationPanel(BuildContext context) {
    final details = _details;
    if (details == null) return const SizedBox.shrink();
    final recommendations = ImageRecommendationEngine.forImage(details);
    return _panel(
      context,
      'Recomendações para esta imagem',
      Column(
        children: recommendations.map((recommendation) {
          final tool = ToolCatalog.all.firstWhere(
            (item) => item.id.name == recommendation.toolId,
            orElse: () => ToolCatalog.primary.first,
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ToolWorkspaceScreen(tool: tool),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: tool.color,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(tool.icon, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              recommendation.title,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              recommendation.description,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _palettePreview(BuildContext context) {
    return _panel(
      context,
      'Cores dominantes',
      Wrap(
        spacing: 9,
        runSpacing: 9,
        children: _paletteColors.map((hex) {
          final value = int.tryParse(hex.substring(1), radix: 16) ?? 0;
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Clipboard.setData(ClipboardData(text: hex)),
            child: Container(
              width: 78,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Container(
                    height: 32,
                    decoration: BoxDecoration(
                      color: Color(0xFF000000 | value),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(hex, style: const TextStyle(fontSize: 10)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _textResultPanel(BuildContext context) {
    final text = _textResult ?? '';
    return _panel(
      context,
      _resultLabel ?? 'Resultado de texto',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(text, maxLines: 8),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => Clipboard.setData(ClipboardData(text: text)),
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copiar'),
              ),
              OutlinedButton.icon(
                onPressed: _shareTextResult,
                icon: const Icon(Icons.share_outlined),
                label: const Text('Partilhar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoControls(BuildContext context) {
    final info = _details!;
    return _panel(
      context,
      'Informação técnica',
      Column(
        children: [
          _infoRow('Resolução', '${info.width} × ${info.height} px'),
          _infoRow('Formato', info.format),
          _infoRow('Tamanho do ficheiro', _formatBytes(info.bytes)),
          _infoRow('Transparência', info.hasAlpha ? 'Suportada' : 'Não detetada'),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _resultPreview(BuildContext context) {
    final isPdf = _resultMimeType == 'application/pdf';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.electricBlue.withValues(alpha: 0.20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isPdf ? Icons.picture_as_pdf_rounded : Icons.check_circle_rounded,
                color: isPdf ? const Color(0xFFEF4444) : AppTheme.cyan,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _resultLabel ?? 'Resultado',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isPdf)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Column(
                children: [
                  Icon(Icons.picture_as_pdf_rounded, size: 58, color: Color(0xFFEF4444)),
                  SizedBox(height: 8),
                  Text('Documento PDF pronto', style: TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.memory(
                _resultBytes!,
                height: 220,
                width: double.infinity,
                fit: BoxFit.contain,
                cacheWidth: 1400,
              ),
            ),
          const SizedBox(height: 9),
          Text(
            'Ficheiro: ${_formatBytes(_resultBytes!.length)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _shareResult,
            icon: const Icon(Icons.share_rounded),
            label: const Text('Partilhar resultado'),
          ),
        ],
      ),
    );
  }

}
