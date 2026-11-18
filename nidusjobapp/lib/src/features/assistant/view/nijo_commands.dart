import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// "/" in the message box: what Nijo can do, one tap away (web
/// slashCommands.ts). [text] is what gets typed in; [open] ones end with a
/// blank for the user to finish.
class SlashCommand {
  final String key;
  final String title;
  final String hint;
  final String text;
  final bool open;

  const SlashCommand(
    this.key,
    this.title,
    this.hint,
    this.text, {
    this.open = false,
  });
}

const slashCommands = [
  SlashCommand(
    'find',
    'Find jobs',
    'Jobs that match your profile',
    'Find jobs that match me',
  ),
  SlashCommand(
    'search',
    'Search jobs',
    'By title, place or keywords',
    'Search jobs for ',
    open: true,
  ),
  SlashCommand(
    'apply',
    'Apply to matches',
    'Every good match in one go',
    'Apply to the jobs that match me',
  ),
  SlashCommand(
    'autopilot',
    'Autopilot',
    'Keep applying to new jobs',
    'Keep applying to new jobs that match me',
  ),
  SlashCommand(
    'compare',
    'Compare jobs',
    'Your best matches side by side — or tick Compare on any job card',
    'Compare my best matching jobs',
  ),
  SlashCommand(
    'cv',
    'Check my CV',
    'ATS score and what to fix',
    'Check my CV and tell me what to fix',
  ),
  SlashCommand(
    'fixcv',
    'Fix my CV for me',
    'Nijo rebuilds it and shows the score before → after',
    'Fix my CV for me',
  ),
  SlashCommand(
    'profile',
    'Profile gaps',
    "What's missing from your profile",
    "What's missing from my profile?",
  ),
  SlashCommand(
    'applications',
    'My applications',
    'Statuses and replies',
    'How are my applications going?',
  ),
  SlashCommand(
    'interviews',
    'Interviews',
    'Invitations and times',
    'Any interview invitations?',
  ),
  SlashCommand(
    'mock',
    'Mock interview',
    'Practise out loud',
    "Let's do a mock interview",
  ),
  SlashCommand(
    'salary',
    'Salary check',
    'What a job pays',
    'What should I ask for as a ',
    open: true,
  ),
  SlashCommand(
    'brief',
    "What's new",
    'Your brief, right now',
    "What's new for me?",
  ),
  SlashCommand(
    'remember',
    'Remember',
    'Something Nijo should always know',
    'Remember: ',
    open: true,
  ),
];

/// The commands a half-typed "/word" matches (all of them for a bare "/");
/// null once a space is typed or nothing matches (web matchSlash).
List<SlashCommand>? matchSlash(String value) {
  if (!value.startsWith('/') || RegExp(r'\s').hasMatch(value)) return null;
  final q = value.substring(1).toLowerCase();
  final hits = slashCommands
      .where((c) => c.key.startsWith(q) || c.title.toLowerCase().contains(q))
      .toList();
  return hits.isEmpty ? null : hits;
}

/// The "/" menu above the message box.
class SlashMenu extends StatelessWidget {
  final List<SlashCommand> commands;
  final ValueChanged<SlashCommand> onPick;

  const SlashMenu({super.key, required this.commands, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'What Nijo can do',
      container: true,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 280),
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.s12,
          0,
          AppSpacing.s12,
          AppSpacing.s8,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.float,
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 6),
          children: [
            for (final c in commands)
              InkWell(
                onTap: () => onPick(c),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          '/${c.key}',
                          style: AppText.caption.copyWith(
                            color: AppColors.brand700,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.label.copyWith(
                                color: AppColors.title,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              c.hint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.micro,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The little "/" keycap (web Commands button and tip).
class SlashKeycap extends StatelessWidget {
  const SlashKeycap({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.brand50,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.brand100),
      ),
      child: Text(
        '/',
        style: AppText.micro.copyWith(
          color: AppColors.brand700,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
