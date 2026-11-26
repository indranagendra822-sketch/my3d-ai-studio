class PreviewScreen extends StatefulWidget {
  final String glbPath;
  const PreviewScreen({super.key, required this.glbPath});
  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  static const String _defaultOrbit = '0deg 65deg 2.8m';
  static const String _defaultFov = '45deg';

  bool _rot = true;
  double _zoomRadius = 2.8;
  int _viewResetTick = 0;

  HttpServer? _localServer;
  String? _localModelUrl;
  bool _startingServer = true;

  @override
  void initState() {
    super.initState();
    _startLocalGlbServer();
  }

  @override
  void dispose() {
    _localServer?.close(force: true);
    super.dispose();
  }

  Future<void> _startLocalGlbServer() async {
    try {
      final glbFile = File(widget.glbPath);
      if (!await glbFile.exists()) {
        if (mounted) setState(() => _startingServer = false);
        return;
      }
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest req) async {
        try {
          if (!await glbFile.exists()) {
            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
            return;
          }
          final bytes = await glbFile.readAsBytes();
          req.response.statusCode = HttpStatus.ok;
          req.response.headers.set('Content-Type', 'model/gltf-binary');
          req.response.headers.set('Access-Control-Allow-Origin', '*');
          req.response.headers.set('Content-Length', bytes.length.toString());
          req.response.add(bytes);
          await req.response.close();
        } catch (_) {
          try {
            await req.response.close();
          } catch (_) {}
        }
      });
      if (mounted) {
        setState(() {
          _localServer = server;
          _localModelUrl = 'http://127.0.0.1:${server.port}/model.glb?t=${DateTime.now().millisecondsSinceEpoch}';
          _startingServer = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _localModelUrl = widget.glbPath.startsWith('file://') ? widget.glbPath : 'file://${widget.glbPath}';
          _startingServer = false;
        });
      }
    }
  }

  void _zoomIn() => setState(() => _zoomRadius = (_zoomRadius - 0.35).clamp(1.2, 5.0));
  void _zoomOut() => setState(() => _zoomRadius = (_zoomRadius + 0.35).clamp(1.2, 5.0));
  void _resetView() {
    setState(() {
      _zoomRadius = 2.8;
      _rot = true;
      _viewResetTick++;
    });
    showToast(context, 'View reset to default');
  }

  @override
  Widget build(BuildContext context) {
    final orbit = '0deg 65deg ${_zoomRadius.toStringAsFixed(2)}m';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '3D Preview',
          maxLines: 1,
          softWrap: false,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Reset View',
            icon: const Icon(Icons.refresh_rounded, color: kLime, size: 26),
            onPressed: _resetView,
          ),
          IconButton(
            tooltip: '360° Auto-Rotate',
            icon: Icon(
              _rot ? Icons.pause_circle_rounded : Icons.play_circle_rounded,
              color: kLime,
              size: 28,
            ),
            onPressed: () => setState(() => _rot = !_rot),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                if (_startingServer || _localModelUrl == null)
                  const Center(child: CircularProgressIndicator(color: kLime))
                else
                  ModelViewer(
                    key: ValueKey('$_rot-$_zoomRadius-$_viewResetTick-$_localModelUrl'),
                    src: _localModelUrl!,
                    alt: 'Generated 3D GLB Model',
                    loading: Loading.eager,
                    autoRotate: _rot,
                    rotationPerSecond: '30deg',
                    cameraControls: true,
                    cameraOrbit: _viewResetTick == 0 && _zoomRadius == 2.8 ? _defaultOrbit : orbit,
                    fieldOfView: _defaultFov,
                    minCameraOrbit: 'auto auto 1.0m',
                    maxCameraOrbit: 'auto auto 6.0m',
                    environmentImage: 'neutral',
                    shadowIntensity: 1.0,
                    backgroundColor: kBg,
                  ),
                Positioned(
                  right: 14,
                  top: 16,
                  child: Column(
                    children: [
                      _viewerActionBtn(Icons.add_rounded, 'Zoom In', _zoomIn),
                      const SizedBox(height: 10),
                      _viewerActionBtn(Icons.remove_rounded, 'Zoom Out', _zoomOut),
                      const SizedBox(height: 10),
                      _viewerActionBtn(Icons.center_focus_strong_rounded, 'Reset View', _resetView),
                    ],
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: kCard.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _rot ? kLime : kBorder),
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _rot = !_rot),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.autorenew_rounded,
                            size: 16,
                            color: _rot ? kLime : Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _rot ? '360° Rotate: ON' : '360° Rotate: OFF',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _rot ? kLime : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            decoration: const BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _chip('GLB', true),
                    const SizedBox(width: 10),
                    _chip('OBJ • Soon', false),
                    const SizedBox(width: 10),
                    _chip('FBX • Soon', false),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Share.shareXFiles([XFile(widget.glbPath)], text: 'My3D AI Studio (.glb)'),
                    icon: const Icon(Icons.download_rounded, color: Colors.black),
                    label: const Text(
                      'Download / Share .GLB',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.black),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kLime,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _viewerActionBtn(IconData icon, String tooltip, VoidCallback onTap) {
    return Material(
      color: kCard.withOpacity(0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: kLime, size: 22),
        ),
      ),
    );
  }

  Widget _chip(String label, bool active) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: active ? kLime : kBg, borderRadius: BorderRadius.circular(20)),
        child: Text(
          label,
          style: TextStyle(color: active ? Colors.black : Colors.grey, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      );
}
