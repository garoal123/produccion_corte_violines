import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/capture_header.dart';
import 'package:production_capture/modules/capture/capture_keyboard.dart';
import 'package:production_capture/modules/capture/label_scanner.dart';
import 'package:production_capture/modules/capture/records_panel.dart';
import 'package:production_capture/modules/capture/section_tabs.dart';
import 'package:production_capture/modules/capture/sections/catalog_section.dart';
import 'package:production_capture/modules/capture/sections/closing_section.dart';
import 'package:production_capture/modules/capture/sections/disposition_panel.dart';
import 'package:production_capture/modules/capture/sections/fields_section.dart';
import 'package:production_capture/modules/capture/sections/measures_section.dart';
import 'package:production_capture/modules/capture/sections/points_section.dart';
import 'package:production_capture/modules/capture/sections/table_section.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';
import 'package:production_capture/widgets/top_bar.dart';

/// Captura: un tercio para la lista de registros o el teclado y dos tercios
/// para el registro. Se arma con la definición del formato.
class CaptureScreen extends StatelessWidget {
  const CaptureScreen({super.key});

  @override
  Widget build(BuildContext context) => GetBuilder<CaptureController>(
        builder: (c) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (c.keyboardOpen) return c.closeKeyboard();
            c.scan != ScanStep.closed ? c.setScan(ScanStep.closed) : c.goHome();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            appBar: TopBar(
              title: '${c.format.shortName} · ${c.code}',
              subtitle: '${Get.find<ShiftService>().shiftOf(c.format).name}'
                  '${Get.find<ShiftService>().isOverdue(c.format) ? ' del ${shortDate(Get.find<ShiftService>().dateOf(c.format))}' : ''} · ${c.saved.length} '
                  '${(c.saved.length == 1 ? c.noun.singular : c.noun.plural).toLowerCase()} '
                  '${c.noun.pick('guardado', 'guardada')}${c.saved.length == 1 ? '' : 's'}',
              onHome: c.goHome,
              keyboardToggle: true,
            ),
            body: SafeArea(
              top: false,
              child: Obx(() {
                final left = Get.find<ShiftService>().keyboardOnLeft.value;
                final side = Expanded(
                  key: const ValueKey('side'),
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: Border(
                        left: left ? BorderSide.none : const BorderSide(color: AppColors.border),
                        right: left ? const BorderSide(color: AppColors.border) : BorderSide.none,
                      ),
                    ),
                    child: ColoredBox(
                      color: AppColors.card,
                      child: c.keyboardOpen
                          ? CaptureKeyboard(c)
                          : c.scan != ScanStep.closed
                              ? LabelScanner(c)
                              : RecordsPanel(c),
                    ),
                  ),
                );
                final main = Expanded(key: const ValueKey('main'), flex: 2, child: _Main(c));
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: left ? [side, main] : [main, side],
                );
              }),
            ),
          ),
        ),
      );
}

class _Main extends StatelessWidget {
  const _Main(this.c);
  final CaptureController c;

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            // Otra sección u otro registro empiezan desde arriba.
            key: ValueKey('${c.index}-${c.sectionId}'),
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
              CaptureHeader(c),
              // Cuando sale de otro formato va antes: es lo primero que se confirma.
              if (c.asksDisposition && c.format.dispositionTitle.isNotEmpty) DispositionPanel(c),
              if (c.schedule?.slots.isNotEmpty ?? false) ReviewSlots(c),
              SectionTabs(c),
              if (c.asksDisposition && c.format.dispositionTitle.isEmpty) DispositionPanel(c),
              _section(),
            ]),
          ),
        ),
        _Footer(c),
      ]);

  Widget _section() {
    final s = c.section;
    final done = c.doneOf(s);
    if (done != null) {
      return Panel(
        title: s.name,
        subtitle: done.title,
        trailing: done.notApplicable
            ? const StatusBadge('No aplica', BadgeTone.neutral)
            : const StatusBadge('Completa', BadgeTone.ok),
        children: [Hint(done.text)],
      );
    }
    return switch (s.type) {
      SectionType.fields => FieldsSection(c),
      SectionType.catalogKeys => CatalogSection(c),
      SectionType.points => PointsSection(c),
      SectionType.measures => MeasuresSection(c),
      SectionType.table => TableSection(c),
      SectionType.closing => ClosingSection(c),
    };
  }
}

class _Footer extends StatelessWidget {
  const _Footer(this.c);
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final errors = c.errors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
          color: AppColors.card, border: Border(top: BorderSide(color: AppColors.border))),
      // Si el aviso no cabe junto a los botones, estos bajan a otra fila.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Row(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
              AppButton('Descartar', tone: ButtonTone.danger, onTap: c.discard),
              if (errors.isNotEmpty) Flexible(child: _message(c.missingText(errors, 1))),
            ]),
            Row(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
              if (c.hasNextSection)
                AppButton('Siguiente sección',
                    tone: ButtonTone.outline, trailing: AppIcons.next, onTap: c.nextSection),
              Flexible(
                child: AppButton(
                  !c.isNew
                      ? 'Guardar cambios'
                      : c.format.isInspection
                          ? 'Guardar ${c.noun.singular.toLowerCase()}'
                          : 'Guardar y siguiente ${c.noun.singular.toLowerCase()}',
                  key: const ValueKey('save'),
                  tone: ButtonTone.success,
                  icon: AppIcons.check,
                  onTap: c.save,
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _message(String text) => Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
        const AppIcon(AppIcons.alert, size: 18, color: AppColors.error),
        Flexible(
          child: Text('Falta: $text',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: appText(14, 18, weight: w600, color: AppColors.error)),
        ),
      ]);
}
