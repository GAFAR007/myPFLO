import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/api/models/project.dart';
import '../../../data/api/projects_repository.dart';
import '../../shell/app_scaffold.dart';

void openProjectShowcase(BuildContext context, PortfolioProject project) {
  final name = project.title.trim().toLowerCase();
  final route = name == 'gafexpress'
      ? ProjectShowcasePage.expressRoute
      : name == 'focus mission'
      ? ProjectShowcasePage.focusRoute
      : null;
  if (route != null) Navigator.pushNamed(context, route, arguments: project);
}

class ProjectShowcasePage extends StatefulWidget {
  const ProjectShowcasePage({
    super.key,
    required this.projectName,
    this.project,
    this.openLink,
  });
  static const expressRoute = '/projects/gafexpress';
  static const focusRoute = '/projects/focus-mission';
  final String projectName;
  final PortfolioProject? project;
  final Future<bool> Function(Uri)? openLink;

  @override
  State<ProjectShowcasePage> createState() => _ProjectShowcasePageState();
}

class _ProjectShowcasePageState extends State<ProjectShowcasePage> {
  Future<PortfolioProject?>? _projectFuture;
  bool get _express => widget.projectName == 'GafExpress';
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_projectFuture != null) return;
    final argument =
        widget.project ?? ModalRoute.of(context)?.settings.arguments;
    if (argument is PortfolioProject &&
        argument.title.trim().toLowerCase() ==
            widget.projectName.toLowerCase()) {
      _projectFuture = Future.value(argument);
    } else {
      _projectFuture = ProjectsRepository().fetchProjects().then((items) {
        for (final project in items) {
          if (project.title.trim().toLowerCase() ==
              widget.projectName.toLowerCase())
            return project;
        }
        return null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final brand = _express
        ? (dark ? const Color(0xFF50D990) : const Color(0xFF007A3D))
        : (dark ? const Color(0xFF8BC4FF) : const Color(0xFF3F5FC8));
    final scenes = _express ? _expressScenes : _focusScenes;
    return AppScaffold(
      title: widget.projectName,
      showBrandWatermark: true,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 25, 20, 60),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1130),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else {
                      Navigator.pushReplacementNamed(context, '/projects');
                    }
                  },
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back to projects'),
                ),
                const SizedBox(height: 16),
                Text(
                  _express
                      ? 'MARKETPLACE / CUSTOMER EXPERIENCE'
                      : 'EDUCATION / STUDENT EXPERIENCE',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: brand,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(widget.projectName, style: theme.textTheme.displayMedium),
                const SizedBox(height: 8),
                Text(
                  _express
                      ? 'Discover, explore and shop in one connected marketplace.'
                      : 'Learn first, answer questions and build confidence, one mission at a time.',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 12),
                FutureBuilder<PortfolioProject?>(
                  future: _projectFuture,
                  builder: (context, snapshot) {
                    final uri = Uri.tryParse(snapshot.data?.url ?? '');
                    if (uri == null ||
                        !{'https', 'http'}.contains(uri.scheme) ||
                        uri.host.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return OutlinedButton.icon(
                      key: const ValueKey('showcase-open-product'),
                      onPressed: () async {
                        final opened =
                            await (widget.openLink?.call(uri) ??
                                launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                ));
                        if (!opened && context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not open product'),
                            ),
                          );
                      },
                      icon: const Icon(Icons.north_east),
                      label: Semantics(
                        label: 'Click here to open ${widget.projectName}',
                        child: const Text('Click here'),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brand,
                        side: BorderSide(color: brand),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 27),
                Text(
                  _express
                      ? 'A closer look at the customer journey'
                      : 'Guided questions across devices',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  _express
                      ? 'Actual archived customer-facing captures. Prices and stock in screenshots are historical.'
                      : 'Actual Focus Mission v2.38.0 screen renders with synthetic practice questions; no learner records or identities.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth >= 700;
                    if (!wide)
                      return _MobileGallery(scenes: scenes, brand: brand);
                    final cell = (box.maxWidth - 14) / 2;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        for (final scene in scenes)
                          SizedBox(
                            width: scene.device == _Device.laptop
                                ? box.maxWidth
                                : cell,
                            child: _SceneCard(scene: scene, brand: brand),
                          ),
                      ],
                    );
                  },
                ),
                if (_express) ...[
                  const SizedBox(height: 25),
                  Text(
                    'More customer screens',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tablet-specific capture and the CAC business-registration journey remain to be verified. No screen has been invented or substituted.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _Device { phone, tablet, laptop }

class _Scene {
  const _Scene(
    this.title,
    this.caption,
    this.asset,
    this.ratio,
    this.device, {
    this.darkAsset,
  });
  final String title, caption, asset;
  final double ratio;
  final _Device device;
  final String? darkAsset;
}

const _expressScenes = [
  _Scene(
    'Sign in',
    'Email-first sign-in and supported provider options.',
    'express-login.png',
    430 / 932,
    _Device.phone,
  ),
  _Scene(
    'Explore the storefront',
    'Interactive packing room and product selection.',
    'express-storefront.png',
    430 / 932,
    _Device.phone,
  ),
  _Scene(
    'Product gallery',
    'Browse actual product photography.',
    'express-gallery.png',
    1080 / 2400,
    _Device.phone,
  ),
  _Scene(
    'Create account',
    'One step at a time in account registration.',
    'express-create.png',
    430 / 932,
    _Device.phone,
  ),
  _Scene(
    'Desktop storefront',
    'A larger customer display with the buying area in view.',
    'express-desktop.png',
    1400 / 900,
    _Device.laptop,
  ),
];
const _focusScenes = [
  _Scene(
    'Phone practice',
    'Answer a Q5 Daily question and see instant feedback.',
    'focus-phone.png',
    420 / 900,
    _Device.phone,
    darkAsset: 'focus-phone-dark.png',
  ),
  _Scene(
    'Tablet practice',
    'Q8 Revision with a selected synthetic answer and feedback.',
    'focus-tablet.png',
    768 / 1024,
    _Device.tablet,
    darkAsset: 'focus-tablet-dark.png',
  ),
  _Scene(
    'Desktop practice',
    'Learn First guidance, a selected answer and progress in the wider layout.',
    'focus-desktop.png',
    1512 / 982,
    _Device.laptop,
    darkAsset: 'focus-desktop-dark.png',
  ),
];

class _MobileGallery extends StatefulWidget {
  const _MobileGallery({required this.scenes, required this.brand});
  final List<_Scene> scenes;
  final Color brand;

  @override
  State<_MobileGallery> createState() => _MobileGalleryState();
}

class _MobileGalleryState extends State<_MobileGallery> {
  final _controller = PageController();
  int _index = 0;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int index) {
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = (MediaQuery.sizeOf(context).height * .87)
        .clamp(450.0, 820.0)
        .toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            key: const ValueKey('project-showcase-carousel'),
            controller: _controller,
            onPageChanged: (index) => setState(() => _index = index),
            itemCount: widget.scenes.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _SceneCard(
                scene: widget.scenes[index],
                brand: widget.brand,
                immersive: true,
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Previous screenshot',
              onPressed: _index == 0 ? null : () => _go(_index - 1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Semantics(
              liveRegion: true,
              label: 'Screenshot ${_index + 1} of ${widget.scenes.length}',
              child: Text(
                '${_index + 1} / ${widget.scenes.length}',
                key: const ValueKey('showcase-page-counter'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next screenshot',
              onPressed: _index + 1 == widget.scenes.length
                  ? null
                  : () => _go(_index + 1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.scenes.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 15 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _index
                      ? widget.brand
                      : theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Swipe to explore',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _SceneCard extends StatelessWidget {
  const _SceneCard({
    required this.scene,
    required this.brand,
    this.immersive = false,
  });
  final _Scene scene;
  final Color brand;
  final bool immersive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    // Preserve authentic pixels; use a restrained device-specific matte.
    final backdropColor = scene.device == _Device.phone
        ? brand
        : scene.device == _Device.tablet
        ? Colors.blueGrey
        : brand;
    final matte = Color.alphaBlend(
      backdropColor.withValues(alpha: dark ? .10 : .055),
      theme.cardColor,
    );
    final width = scene.device == _Device.phone
        ? (immersive ? 320.0 : 180.0)
        : scene.device == _Device.tablet
        ? (immersive ? 420.0 : 270.0)
        : 620.0;
    final frame = SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(scene.device == _Device.phone ? 5 : 8),
            decoration: BoxDecoration(
              color: const Color(0xFF22272A),
              borderRadius: BorderRadius.circular(
                scene.device == _Device.phone ? 20 : 12,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .17),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                scene.device == _Device.phone ? 15 : 5,
              ),
              child: AspectRatio(
                aspectRatio: scene.ratio,
                child: Image.asset(
                  'assets/showcase/${dark && scene.darkAsset != null ? scene.darkAsset! : scene.asset}',
                  key: ValueKey('showcase-image-${scene.asset}'),
                  fit: BoxFit.contain,
                  semanticLabel: scene.title,
                ),
              ),
            ),
          ),
          if (scene.device == _Device.laptop)
            Container(
              height: 9,
              decoration: BoxDecoration(
                color: const Color(0xFF788084),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
    return Container(
      padding: EdgeInsets.all(immersive ? 14 : 22),
      decoration: BoxDecoration(
        color: matte,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(scene.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 5),
          Text(scene.caption, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          if (immersive)
            Expanded(
              child: FittedBox(fit: BoxFit.contain, child: frame),
            )
          else
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width),
                child: frame,
              ),
            ),
        ],
      ),
    );
  }
}
