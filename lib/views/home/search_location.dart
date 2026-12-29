import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';

class SearchLocationScreen extends StatefulWidget {
  const SearchLocationScreen({Key? key}) : super(key: key);

  @override
  State<SearchLocationScreen> createState() => _SearchLocationScreenState();
}

class _SearchLocationScreenState extends State<SearchLocationScreen>
    with SingleTickerProviderStateMixin {
  final List<String> suggestions = [
    'Central Park',
    'Airport Terminal',
    'City Mall',
    'University Campus',
    'Business Center',
  ];

  late AnimationController _controller;
  late Animation<double> _bgAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _bgAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Search Location',
            style: TextStyle(color: Color.fromARGB(255, 28, 27, 27))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back,
              color: Color.fromARGB(255, 20, 20, 20)),
          onPressed: () => Get.back(),
        ),
      ),
      body: AnimatedBuilder(
        animation: _bgAnimation,
        builder: (context, child) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(theme.colorScheme.primary,
                      theme.colorScheme.secondary, _bgAnimation.value)!,
                  Color.lerp(theme.colorScheme.secondary,
                      theme.colorScheme.tertiary, _bgAnimation.value)!,
                ],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 500,
                        minWidth: 280,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: media.size.width < 600 ? 16 : 32,
                          vertical: 24,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Hero(
                              tag: 'searchBar',
                              child: Material(
                                color: Colors.transparent,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withValues(alpha: 0.18 * 255),
                                    borderRadius: BorderRadius.circular(30),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                    border: Border.all(
                                      color: Colors.white
                                          .withValues(alpha: 0.08 * 255),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: TextField(
                                    decoration: InputDecoration(
                                      hintText: 'Search for a location',
                                      hintStyle: theme.textTheme.bodyLarge
                                          ?.copyWith(
                                              color: const Color.fromARGB(
                                                  179, 18, 17, 17)),
                                      filled: true,
                                      fillColor: Colors.transparent,
                                      prefixIcon: const Icon(Icons.search,
                                          color: Colors.white),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(30),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 18, horizontal: 0),
                                    ),
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                        color: Colors.white, fontSize: 18),
                                    readOnly: true,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text('Suggestions',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                )),
                            const SizedBox(height: 18),
                            Expanded(
                              child: ListView.builder(
                                itemCount: suggestions.length,
                                itemBuilder: (context, index) {
                                  final suggestion = suggestions[index];
                                  return _AnimatedSuggestionCard(
                                    index: index,
                                    suggestion: suggestion,
                                    onTap: () => Get.toNamed(
                                      AppRoutes.pickupConfirmation,
                                      arguments: suggestion,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedSuggestionCard extends StatelessWidget {
  final int index;
  final String suggestion;
  final VoidCallback onTap;

  const _AnimatedSuggestionCard({
    required this.index,
    required this.suggestion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + index * 80),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 30),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.22 * 255),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10 * 255),
              width: 1,
            ),
          ),
          child: ListTile(
            leading: Icon(Icons.location_on,
                color: theme.colorScheme.primary, size: 28),
            title: Row(
              children: [
                Text(
                  suggestion,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.place,
                    color: const Color.fromARGB(255, 150, 149, 149),
                    size: 20), // Added icon next to suggestion
              ],
            ),
            trailing:
                Icon(Icons.arrow_forward_ios, color: Colors.black26, size: 18),
          ),
        ),
      ),
    );
  }
}
