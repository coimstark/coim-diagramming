import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';
import 'package:diagram_flutter/diagram_flutter.dart';
import 'package:flutter/widgets.dart';

import '../controller/bpmn_modeler_controller.dart';
import '../widgets/bpmn_feel_editor.dart';

/// Searchable entry shown in the BPMN element palette (`bpmn-js` PaletteProvider).
final class BpmnPaletteEntry {
  const BpmnPaletteEntry({
    required this.id,
    required this.group,
    required this.label,
    required this.iconType,
    required this.onSelect,
    this.eventDefinitionType,
    this.keywords = const <String>[],
    this.iconData,
    this.createFactory,
    this.shortcut,
  });

  final String id;
  final String group;
  final String label;
  final String iconType;
  final String? eventDefinitionType;
  final List<String> keywords;
  final IconData? iconData;
  final String? shortcut;
  final DiagramShapeCreateFactory? createFactory;
  final void Function(BpmnModelerController controller) onSelect;
}

/// Extensibility contract for adding or overriding palette entries.
abstract class BpmnPaletteProvider {
  const BpmnPaletteProvider();

  int get priority => 1000;

  List<BpmnPaletteEntry> getEntries(BpmnModelerController controller);
}

/// Contextual quick-action displayed on the Context Pad for selected element(s).
final class BpmnContextPadEntry {
  const BpmnContextPadEntry({
    required this.id,
    required this.group,
    required this.label,
    required this.onTap,
    this.iconType,
    this.eventDefinitionType,
    this.iconData,
    this.isDestructive = false,
  });

  final String id;
  final String group;
  final String label;
  final String? iconType;
  final String? eventDefinitionType;
  final IconData? iconData;
  final bool isDestructive;
  final void Function(
    BpmnModelerController controller,
    List<DiagramElement> elements,
  ) onTap;
}

/// Extensibility contract for adding or overriding Context Pad actions.
abstract class BpmnContextPadProvider {
  const BpmnContextPadProvider();

  int get priority => 1000;

  List<BpmnContextPadEntry> getEntries(
    BpmnModelerController controller,
    List<DiagramElement> elements,
  );
}

void _noopPropertyChanged(Object? _) {}

/// Field editor kind rendered by `BpmnPropertiesPanel`.
enum BpmnPropertyFieldKind {
  text,
  multiline,
  checkbox,
  dropdown,
  number,
  keyValueList,
  color,
  feel,
  collection,
  actionRow,
}

/// Selectable dropdown option for [BpmnPropertyFieldKind.dropdown].
final class BpmnPropertyOption {
  const BpmnPropertyOption({required this.value, required this.label});
  final String value;
  final String label;
}

/// Single repeatable item rendered inside [BpmnPropertyFieldKind.collection].
final class BpmnPropertyCollectionItem {
  const BpmnPropertyCollectionItem({
    required this.id,
    required this.title,
    required this.fields,
    this.subtitle,
    this.onDelete,
    this.initiallyExpanded = false,
  });

  final String id;
  final String title;
  final String? subtitle;
  final List<BpmnPropertyField> fields;
  final VoidCallback? onDelete;
  final bool initiallyExpanded;
}

/// Interactive button action rendered inside [BpmnPropertyFieldKind.actionRow].
final class BpmnPropertyAction {
  const BpmnPropertyAction({
    required this.id,
    required this.label,
    this.icon,
    this.isPrimary = false,
    this.isDestructive = false,
    this.onPressed,
  });

  final String id;
  final String label;
  final IconData? icon;
  final bool isPrimary;
  final bool isDestructive;
  final void Function(BuildContext context)? onPressed;
}

/// Declarative property field bound to the active BPMN element.
final class BpmnPropertyField {
  const BpmnPropertyField({
    required this.id,
    required this.label,
    required this.kind,
    this.value,
    this.onChanged = _noopPropertyChanged,
    this.helperText,
    this.readOnly = false,
    this.options = const <BpmnPropertyOption>[],
    this.validator,
    this.feelMode = BpmnFeelMode.optional,
    this.feelDialect = FeelDialect.expression,
    this.feelVariables = const <FeelVariableInfo>[],
    this.collectionItems = const <BpmnPropertyCollectionItem>[],
    this.addItemLabel,
    this.onAddItem,
    this.emptyCollectionText,
    this.actions = const <BpmnPropertyAction>[],
    this.badgeText,
    this.isWarning = false,
  });

  final String id;
  final String label;
  final BpmnPropertyFieldKind kind;
  final Object? value;
  final String? helperText;
  final bool readOnly;
  final List<BpmnPropertyOption> options;
  final String? Function(Object? value)? validator;
  final void Function(Object? nextValue) onChanged;
  final BpmnFeelMode feelMode;
  final FeelDialect feelDialect;
  final List<FeelVariableInfo> feelVariables;
  final List<BpmnPropertyCollectionItem> collectionItems;
  final String? addItemLabel;
  final VoidCallback? onAddItem;
  final String? emptyCollectionText;
  final List<BpmnPropertyAction> actions;
  final String? badgeText;
  final bool isWarning;
}

/// Collapsible section of [BpmnPropertyField]s inside `BpmnPropertiesPanel`.
final class BpmnPropertyGroup {
  const BpmnPropertyGroup({
    required this.id,
    required this.label,
    required this.fields,
    this.initiallyExpanded = true,
  });

  final String id;
  final String label;
  final List<BpmnPropertyField> fields;
  final bool initiallyExpanded;
}

/// Extensibility contract for adding property editor groups (`bpmn-js-properties-panel`).
abstract class BpmnPropertiesProvider {
  const BpmnPropertiesProvider();

  int get priority => 1000;

  List<BpmnPropertyGroup> getGroups(
    BpmnModelerController controller,
    DiagramElement element,
  );

  List<BpmnPropertyGroup> getMultiSelectionGroups(
    BpmnModelerController controller,
    List<DiagramElement> elements,
  ) =>
      const <BpmnPropertyGroup>[];
}
