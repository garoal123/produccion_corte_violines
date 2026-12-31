import 'package:flutter/material.dart';

import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/table_rows.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/sync/home_adapter.dart' show pluralOf;
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Franjas de revisión del turno con su estado.
class ReviewSlots extends StatelessWidget {
  const ReviewSlots(this.c, {super.key});
  final CaptureController c;

  static const _perRow = 13;

  @override
  Widget build(BuildContext context) {
    final slots = c.schedule!.slots;
    if (!c.schedule!.plan.compactSlots) {
      return Row(spacing: 8, children: [for (final s in slots) Expanded(child: _slot(s))]);
    }
    return Column(spacing: 6, children: [
      for (var i = 0; i < slots.length; i += _perRow)
        Row(spacing: 6, children: [
          for (var j = i; j < i + _perRow; j++)
            Expanded(child: j < slots.length ? _slot(slots[j], compact: true) : const SizedBox()),
        ]),
    ]);
  }

  Widget _slot(ReviewSlot slot, {bool compact = false}) {
    final plan = c.schedule!.plan;
    final state = c.slotState(slot);
    final current = c.record.slot == slot.id;
    final (fg, bg, sign) = switch (state) {
      SlotState.complete => (AppColors.ok, AppColors.okSoft, ''),
      SlotState.alert => (AppColors.warning, AppColors.warningSoft, '!'),
      SlotState.missed => (AppColors.error, AppColors.errorSoft, '–'),
      SlotState.current => (AppColors.navy, AppColors.card, '•'),
      SlotState.idle => (AppColors.closed, AppColors.closedSoft, '–'),
      SlotState.pending => (AppColors.ink, AppColors.card, '–'),
    };
    final text = c.slotText(slot);
    return Tappable(
      key: ValueKey('slot-${slot.id}'),
      onTap: () => c.openSlot(slot),
      selected: current,
      label: '${c.format.byUnit ? plan.unitPrefix : 'Revisión '}${slot.label}: $text',
      radius: 10,
      minHeight: compact ? 46 : 52,
      color: bg,
      dashed: state == SlotState.pending && !current,
      border: BorderSide(
        color: current ? AppColors.violet : (bg == AppColors.card ? AppColors.borderStrong : bg),
        width: 2,
      ),
      padding: compact ? const EdgeInsets.all(4) : const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        _fit(slot.label, appText(15, 20, weight: w700, color: AppColors.navy)),
        // La fuente no trae la palomita: va como icono.
        if (compact && state == SlotState.complete)
          SizedBox(height: 14, child: AppIcon(AppIcons.check.withStroke(3), size: 13, color: fg))
        else if (compact)
          _fit(sign, appText(12, 14, weight: w700, color: fg))
        else
          _fit(text, appText(11, 14, weight: w700, color: fg)),
      ]),
    );
  }

  Widget _fit(String text, TextStyle style) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: style));
}

enum _TabState { ok, alert, missing, open }

/// Pestañas de las secciones con su avance.
class SectionTabs extends StatelessWidget {
  const SectionTabs(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final errors = c.errors;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration:
          BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), boxShadow: AppShadows.card),
      child: LayoutBuilder(builder: (context, box) {
        final n = c.sections.length;
        // Con cinco a 1024, «Desperdicio» solo cabe entera sin la marca al lado.
        final narrow = (box.maxWidth - 8 * (n - 1)) / n < 140;
        return Row(spacing: 8, children: [
          for (final s in c.sections)
            Expanded(child: _tab(s, errors.where((e) => e.sectionId == s.id).length, narrow)),
        ]);
      }),
    );
  }

  Widget _tab(FormatSection s, int errors, bool narrow) {
    final on = s.id == c.sectionId;
    final (text, state, badge) = _progress(s, errors);
    final name = Text(s.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: narrow ? TextAlign.center : null,
        style: appText(15, 20, weight: w700, color: on ? Colors.white : AppColors.navy));
    final progress = Text(text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: appText(12, 16, weight: w600, color: on ? AppColors.inkNav : AppColors.ink));
    return Tappable(
      key: ValueKey('tab-${s.id}'),
      onTap: () => c.openSection(s.id),
      selected: on,
      radius: 10,
      minHeight: 56,
      color: on ? AppColors.navy : Colors.transparent,
      padding: narrow ? const EdgeInsets.all(4) : const EdgeInsets.symmetric(horizontal: 8),
      child: narrow
          ? Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 2, children: [
              name,
              Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 4, children: [
                _badge(state, badge),
                Flexible(child: progress),
              ]),
            ])
          : Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 8, children: [
              _badge(state, badge),
              Flexible(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, progress]),
              ),
            ]),
    );
  }

  Widget _badge(_TabState state, String text) {
    final (fg, bg) = switch (state) {
      _TabState.ok => (Colors.white, AppColors.ok),
      _TabState.alert => (Colors.white, AppColors.error),
      _TabState.missing => (AppColors.warning, AppColors.warningSoft),
      _TabState.open => (AppColors.ink, AppColors.rowAlt),
    };
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: state == _TabState.missing ? Border.all(color: AppColors.warning, width: 2) : null,
      ),
      child: state == _TabState.ok
          ? AppIcon(AppIcons.check.withStroke(3), size: 15, color: fg)
          : Text(text, style: appText(13, 16, weight: w700, color: fg)),
    );
  }

  (String, _TabState, String) _progress(FormatSection s, int errors) {
    final r = c.record;
    final done = c.doneOf(s);
    if (done != null) return (done.notApplicable ? 'No aplica' : 'Completa', _TabState.ok, '');
    _TabState pick({required bool open, required bool alert}) => errors > 0
        ? _TabState.missing
        : open
            ? _TabState.open
            : (alert ? _TabState.alert : _TabState.ok);

    switch (s.type) {
      case SectionType.points:
        final answered = s.fields.where((f) => r.points[f.id] != null).length;
        final left = s.fields.length - answered;
        return (
          '$answered de ${s.fields.length}',
          pick(open: left > 0, alert: s.fields.any((f) => r.points[f.id] == PointAnswer.nonconforming)),
          left > 0 ? '$left' : '!',
        );
      case SectionType.measures:
        final states = [for (final f in s.fields) c.checker.measure(f, r).state];
        int count(MeasureState m) => states.where((x) => x == m).length;
        final pending = count(MeasureState.pending), outside = count(MeasureState.outside);
        final total = states.length - count(MeasureState.notApplicable);
        return (
          '${total - pending} de $total',
          pick(open: pending > 0, alert: outside > 0),
          '${pending > 0 ? pending : (outside > 0 ? outside : errors)}',
        );
      case SectionType.fields:
        bool filled(FormatField f) => r.value(f.id).trim().isNotEmpty;
        final open = s.fields.where((f) => f.required && !filled(f)).length;
        final manual = s.fields.where((f) => !f.automatic);
        return (
          '${manual.where(filled).length} de ${manual.length}',
          pick(open: open > 0, alert: false),
          '${errors > 0 ? errors : open}',
        );
      case SectionType.catalogKeys:
        final n = s.catalogs.fold(0, (sum, id) => sum + (r.keys[id]?.length ?? 0));
        return (n == 0 ? 'Sin claves' : '$n clave${n == 1 ? '' : 's'}', pick(open: false, alert: false), '$errors');
      case SectionType.table:
        final rows = c.rowsOf(s).where((x) => !x.isEmpty).toList();
        final open = rows
            .expand((x) => TableRows.asked(c.format, s, x).where((f) => f.required && x.value(f.id).trim().isEmpty))
            .length;
        final name = s.rowName.toLowerCase();
        return (
          rows.isEmpty ? 'Sin ${pluralOf(name)}' : '${rows.length} ${rows.length == 1 ? name : pluralOf(name)}',
          pick(
              open: open > 0 || (rows.isEmpty && !s.canBeEmpty),
              alert: rows.any((x) => TableRows.alertsOf(c.format, s, x, r).isNotEmpty)),
          errors > 0 ? '$errors' : open > 0 ? '$open' : '!',
        );
      case SectionType.closing:
        final n = c.checker.evaluate(r, c.saved).where((x) => x.alert).length;
        return (
          n == 0 ? 'Sin alertas' : '$n alerta${n == 1 ? '' : 's'}',
          pick(open: false, alert: n > 0),
          errors > 0 ? '!' : '$n',
        );
    }
  }
}
