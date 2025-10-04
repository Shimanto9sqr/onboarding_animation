import 'package:animation_project/constants.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {

  int _index = 0;

  List<String> title = [
    'Your Own Digital Card',
    'Connect by QR',
    'Scan Smarter with AI',
    'From Paper to Digital',
    'Your Smart Rolodex',
    'Join Cardlinx Today',
  ];
  List<String> content = [
    'Create your digital visiting card and share it instantly to connect with other people or users.',
    'Easily share your visiting card with others. Just show your card’s QR code to connect instantly.',
    'Instantly scan any visiting card with AI and capture details accurately in seconds.',
    'Every scanned card is converted into a digital card. Access the original card anytime you need.',
    'Keep all your cards organized in one smart Rolodex, making it easy to find and connect anytime.',
    'Log in or create a new account to unlock all features and start your journey with Cardlinx.',
  ];

  // Ten rive assets for pages 0..9 (index 10 is login)
  final List<String> _riveAssets = List.generate(
    10,
        (i) => 'assets/rive/anim_${i + 1}.riv',
  ); // anim_1.riv ... anim_10.riv

  late final List<Map<String, String>> _pages = List.generate(6, (i) {
    return {
      'title': title[i],
      'content': content[i],
    };
  });

  late final AnimationController _dotPulseController;

  static const Duration _transitionDuration = Duration(milliseconds: 1500);

  late RiveAnimation animation;
  late StateMachineController stateMachineController;
  SMITrigger? _nextTrigger;
  SMITrigger? _backTrigger;

  @override
  void initState() {
    super.initState();
    _dotPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    animation = RiveAnimation.asset(
      'assets/rive_onboarding_animation_2triggers.riv',
      artboard: 'Artboard',
      fit: BoxFit.contain,
      onInit: onRiveInit,
    );
  }

  @override
  void dispose() {
    _dotPulseController.dispose();
    stateMachineController.dispose();
    super.dispose();
  }

  void onRiveInit(Artboard artboard){
    stateMachineController = StateMachineController.fromArtboard(artboard,'State Machine')!;
    artboard.addController(stateMachineController);
    final stateMachine = stateMachineController.stateMachine;
    print('State Machine name : ${stateMachine.name}');
    // for(final trigger in stateMachine.inputs){
    //   print('input exist?:${trigger.name}');
    //   if(trigger.name=='Screen Number'){
    //     continue;
    //   }
    //   triggerInput.add(stateMachineController.findInput<bool>(trigger.name) as SMITrigger);
    // }
    _nextTrigger = stateMachineController.findInput<bool>('Next Button') as SMITrigger?;
    _backTrigger = stateMachineController.findInput<bool>('back') as SMITrigger?;
  }

  void _next() {
    if (_index < 5) {
      setState(() {
        _index++;
        _nextTrigger!.fire();
      });
      _playDotPulse();
    } else {
      _gotoLoginAction();
    }
  }
  void _back(){
    if(_index>0){
      setState(() {
        _index--;
        _backTrigger!.fire();
      });
      _playDotPulse();
    }
  }

  void _skipToLast() {
    setState(() {
      _index = 5;
    });
    _playDotPulse();
  }

  void _playDotPulse() {
    _dotPulseController.forward(from: 0.0);
  }

  void _gotoLoginAction() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Onboarding finished — go to Login route')),
    );
  }

  bool get _isLoginPage => _index == 5;
  bool get _showAnimation => !_isLoginPage;

  // preventing the new child's slide from pushing it.
  Widget _customLayoutBuilder(Widget? currentChild, List<Widget> previousChildren) {
    // 1. Prepare the outgoing widgets (Fade and Scale Out)
    final List<Widget> outgoing = previousChildren.map((child) {
      // The child's animation is run over the full _transitionDuration (700ms)

      // Scale: 1.0 to 0.0 over the first half (0.0 to 0.5)
      late final AnimationController controller = AnimationController(
        duration: const Duration(milliseconds: 3000),
        vsync: this,
      );
      final scaleAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: const Interval(0.0, 1.0 , curve: Curves.easeOutCubic),
        ),
      );

      // Fade: 1.0 to 0.0 over the first half (0.0 to 0.5)
      final fadeAnimation = CurvedAnimation(
          parent: controller,
          curve: const Interval(0.0, 1.0 , curve: Curves.easeOutCubic)
      );

      // Wrap the outgoing widget in the Scale and Fade transition
      return FadeTransition(
        opacity: fadeAnimation,
        child: ScaleTransition(
          scale: scaleAnimation,
          child: child,
        ),
      );
    }).toList();

    // 2. Combine the outgoing widgets with the incoming widget in a Stack
    return Stack(
      alignment: Alignment.center, // Keep the text centered during transition
      children: [
        ...outgoing, // The fading/scaling widgets
        if (currentChild != null) currentChild, // The sliding-in widget
      ],
    );
  }


  Widget _buildRefinedTransition(Widget child, Animation<double> animation) {
    final String keyString = (child.key as ValueKey<String>).value;
    final bool isTitle = keyString.startsWith('title');

    // Determine the entry point (Title from UP, Content from DOWN)
    final Offset beginOffset = isTitle
        ? const Offset(0.0, -1.5) // Title comes from UP
        : const Offset(0.0, 1.5);  // Content comes from DOWN

    // Smooth slide-in interval (0.0 to 1.0)
    const entryInterval = Interval(0.0, 1.0, curve: Curves.easeOutCubic);

    final slideInAnimation = Tween<Offset>(
      begin: beginOffset,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: entryInterval));

    final fadeInAnimation = CurvedAnimation(parent: animation, curve: entryInterval);

    return SlideTransition(
      position: slideInAnimation,
      // The new text fades in while it slides
      child: FadeTransition(opacity: fadeInAnimation, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double containerTopPadding = 20;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        //alignment: Alignment.bottomCenter,
        children: [
          if (_showAnimation)
            Positioned(
              top: 5.0,
              left: 0,
              right: 0,
              bottom: 200,
              child: Transform.scale(
                scale: 1,
                child: animation,
              ),
            ),

          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: _buildBottomContainer(containerTopPadding),
          ),
        ],
      ),
    );
  }

  // Widget _buildRiveWidget() {
  //   final int assetIndex = (_index.clamp(0, _riveAssets.length - 1));
  //   final assetPath = _riveAssets[assetIndex];
  //
  //   return Padding(
  //     padding: const EdgeInsets.symmetric(horizontal: 12.0),
  //     child: RiveAnimation.asset(
  //       assetPath,
  //       fit: BoxFit.contain,
  //     ),
  //   );
  // }

  Widget _buildBottomContainer(double topPadding) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(40),
      color: ConstantColor.kPrimary,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        height: MediaQuery.sizeOf(context).height * 0.40,
        constraints: const BoxConstraints(minHeight: 180),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 20),
            if (!_isLoginPage) ...[
              _buildAnimatedDots(),
              const SizedBox(height: 12),
            ],
            SizedBox(height: 40),

            AnimatedSwitcher(
              duration: _transitionDuration,
              transitionBuilder: _buildRefinedTransition,
              layoutBuilder: _customLayoutBuilder,
              child: Text(
                _pages[_index]['title']!,
                key: ValueKey('title_$_index'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            SizedBox(height: 10),

            // Content (slides from bottom into place)
            AnimatedSwitcher(
              duration: _transitionDuration,
              transitionBuilder: _buildRefinedTransition,
              layoutBuilder: _customLayoutBuilder, // AND HERE
              child: Text(
                _pages[_index]['content']!,
                key: ValueKey('content_$_index'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.95),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),

            Spacer(),

            // Bottom row: Skip + Next OR Login layout if last page
            if (!_isLoginPage)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _skipToLast,
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _back,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Back'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: ConstantColor.kPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      SizedBox(width: 10,),
                      ElevatedButton.icon(
                        onPressed: _next,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Next'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: ConstantColor.kPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  )

                ],
              )
            else
              _buildLoginLayout(),
          ],
        ),
      ),
    );
  }

  // The login style layout (for page index 10)
  Widget _buildLoginLayout() {
    return Column(
      children: [
        // big white login button full width
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _gotoLoginAction,
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.login, color: ConstantColor.kPrimary),
            ),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Login',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ConstantColor.kPrimary,
                ),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor:ConstantColor.kPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Don't have account? ",
              style: TextStyle(color: Colors.white),
            ),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Create New tapped')),
                );
              },
              child: const Text(
                'Create New',
                style: TextStyle(
                  color: Colors.white,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Animated dot row: current + neighbour emphasis
  Widget _buildAnimatedDots() {
    final int count = 5; // fixed 10 dots
    return AnimatedBuilder(
      animation: _dotPulseController,
      builder: (context, child) {
        final pulse = Curves.easeOut.transform(_dotPulseController.value);

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(count, (i) {
            final bool active = (i == _index && _index < 5);
            final bool leftNeighbor = (i == _index - 1 && _index > 0);
            final bool rightNeighbor = (i == _index + 1 && _index < 5);

            double baseSize = active ? 16.0 : 10.0;
            double extra = 0.0;
            if (active) extra = 2.0 * pulse;
            if (leftNeighbor || rightNeighbor) extra = 1.2 * pulse;

            final double size = baseSize + extra;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: active ? Colors.white : Colors.white.withOpacity(0.45),
                shape: BoxShape.circle,
                boxShadow: active
                    ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
                    : null,
              ),
            );
          }),
        );
      },
    );
  }
}