import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

class LearningScene extends StatelessWidget {
  const LearningScene({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Um livro conecta o aprendizado à sua localização',
      image: true,
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 1.4,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: constraints.maxWidth * 0.82,
                    height: constraints.maxWidth * 0.58,
                    decoration: BoxDecoration(
                      color: AppColors.paleBlue,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  Transform.rotate(
                    angle: -0.10,
                    child: Container(
                      width: constraints.maxWidth * 0.55,
                      height: constraints.maxHeight * 0.70,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: AppTokens.cardShadow,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.auto_stories_rounded,
                          size: 80,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: constraints.maxWidth * 0.10,
                    top: constraints.maxHeight * 0.02,
                    child: _Tile(
                      color: AppColors.paleMint,
                      child: Icon(
                        Icons.location_on_rounded,
                        color: AppColors.accent,
                        size: 42,
                      ),
                    ),
                  ),
                  Positioned(
                    left: constraints.maxWidth * 0.03,
                    bottom: constraints.maxHeight * 0.10,
                    child: _Tile(
                      color: AppColors.warm,
                      child: Icon(
                        Icons.lightbulb_outline_rounded,
                        color: AppColors.primary,
                        size: 34,
                      ),
                    ),
                  ),
                  Positioned(
                    right: constraints.maxWidth * 0.09,
                    bottom: constraints.maxHeight * 0.02,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.onPrimary,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: AppTokens.cardShadow,
                      ),
                      child: Icon(
                        Icons.people_alt_outlined,
                        color: AppColors.secondary,
                        size: 30,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.onPrimary, width: 4),
    ),
    child: child,
  );
}
