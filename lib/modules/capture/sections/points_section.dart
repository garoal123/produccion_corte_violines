import 'package:flutter/material.dart';

import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Puntos de verificación o actividades de limpieza, con dos o tres respuestas.
class PointsSection extends StatelessWidget {
  const PointsSection(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final s = c.section;
    final failed = {for (final e in c.errors) ...e.fieldIds};
    final answers = c.format.answers, cleaning = answers == AnswerSet.cleaning;
    final help = switch (s.oncePer) {
      OncePer.shift => 'Se llena una vez por turno, al inicio.',
      OncePer.order => 'Se llena una vez por ${c.schedule?.plan.orderNoun ?? 'orden'}, antes de imprimir.',
      OncePer.week || null => cleaning ? 'Marca cada actividad.' : 'Marca cada punto.',
    };
    final answered = s.fields.where((f) => c.record.points[f.id] != null).length;
    return Panel(
      title: s.name,
      subtitle: '$help Un${cleaning ? 'a' : ''} ${answers.bad} queda con alerta.'
          '${s.oncePer == OncePer.week ? ' Se llena una vez por semana.' : ''}',
      trailing: Row(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
        if (s.quickFill && answered < s.fields.length)
          HelperButton('Todo ${answers.good.toLowerCase()}', icon: AppIcons.check.withStroke(2.4), onTap: c.answerRemaining),
        StatusBadge('$answered de ${s.fields.length}', BadgeTone.neutral),
      ]),
      children: [
        BorderedList(children: [
          for (final f in s.fields)
            Container(
              color: failed.contains(f.id) ? AppColors.errorSoft : null,
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(spacing: 16, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
                    Text(f.label, style: appText(16, 21, weight: w600, color: AppColors.navy)),
                    if (f.detail.isNotEmpty) Text(f.detail, style: appText(12, 16, weight: w600)),
                  ]),
                ),
                SizedBox(
                  width: 372,
                  child: Row(spacing: 8, children: [
                    _answer(f, PointAnswer.conforming, AppColors.ok, 100),
                    _answer(f, PointAnswer.nonconforming, AppColors.error, answers.canSkip ? 115 : 100),
                    if (answers.canSkip) _answer(f, PointAnswer.notApplicable, AppColors.closed, 70),
                  ]),
                ),
              ]),
            ),
        ]),
      ],
    );
  }

  Widget _answer(FormatField f, PointAnswer a, Color color, int flex) {
    final on = c.record.points[f.id] == a;
    return Expanded(
      flex: flex,
      child: Tappable(
        key: ValueKey('point-${f.id}-${a.name}'),
        onTap: () => c.answerPoint(f, a),
        selected: on,
        radius: 10,
        minHeight: 48,
        color: on ? color : AppColors.card,
        border: BorderSide(color: on ? color : AppColors.borderStrong, width: 2),
        child: Center(
          child: Text(a.label(c.format.answers), style: appText(14, 20, weight: w700, color: on ? Colors.white : AppColors.navy)),
        ),
      ),
    );
  }
}
