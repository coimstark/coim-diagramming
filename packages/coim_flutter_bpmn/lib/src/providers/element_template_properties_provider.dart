import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/coim_bpmn_controller.dart';
import '../widgets/bpmn_element_template_picker.dart';
import '../widgets/bpmn_feel_editor.dart';

/// Drives native Template header actions (Select/Upgrade/Change/Unlink/Remove)
/// and schema-backed property groups with conditional visibility & validation.
class ElementTemplatePropertiesProvider extends BpmnPropertiesProvider {
  const ElementTemplatePropertiesProvider();

  @override
  int get priority => 950;

  @override
  List<BpmnPropertyGroup> getGroups(
    CoimBpmnController controller,
    DiagramElement element,
  ) {
    if (element is! DiagramShape) return const <BpmnPropertyGroup>[];
    final bo = getBusinessObject(element);
    if (bo == null) return const <BpmnPropertyGroup>[];

    final appliedId = ElementTemplateRegistry.readAppliedTemplateId(bo);
    final appliedVersion = ElementTemplateRegistry.readAppliedTemplateVersion(
      bo,
    );
    final template = controller.resolveAppliedTemplate(element);

    // No template currently applied.
    if (appliedId == null) {
      final applicable = controller.findApplicableTemplates(element);
      if (applicable.isEmpty) return const <BpmnPropertyGroup>[];

      return <BpmnPropertyGroup>[
        BpmnPropertyGroup(
          id: 'elementTemplate.chooser',
          label: 'Template',
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'elementTemplate.selectAction',
              label: 'Element Template',
              helperText:
                  '${applicable.length} compatible template${applicable.length == 1 ? '' : 's'} available',
              kind: BpmnPropertyFieldKind.actionRow,
              readOnly: controller.readOnly,
              actions: <BpmnPropertyAction>[
                BpmnPropertyAction(
                  id: 'selectTemplate',
                  label: 'Select template',
                  icon: Icons.extension_outlined,
                  isPrimary: true,
                  onPressed: (ctx) => BpmnElementTemplatePicker.show(
                    ctx,
                    controller: controller,
                    element: element,
                  ),
                ),
              ],
            ),
          ],
        ),
      ];
    }

    // Template ID present on element, but definition missing from registry.
    if (template == null) {
      return <BpmnPropertyGroup>[
        BpmnPropertyGroup(
          id: 'elementTemplate.missing',
          label: 'Template',
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'elementTemplate.missingAction',
              label: 'Unknown template "$appliedId"',
              badgeText: appliedVersion != null ? 'v$appliedVersion' : null,
              helperText:
                  'Template definition is not registered in this workspace. '
                  'Existing XML attributes remain preserved.',
              kind: BpmnPropertyFieldKind.actionRow,
              isWarning: true,
              readOnly: controller.readOnly,
              actions: <BpmnPropertyAction>[
                BpmnPropertyAction(
                  id: 'changeTemplate',
                  label: 'Change',
                  icon: Icons.swap_horiz,
                  onPressed: (ctx) => BpmnElementTemplatePicker.show(
                    ctx,
                    controller: controller,
                    element: element,
                  ),
                ),
                BpmnPropertyAction(
                  id: 'unlinkTemplate',
                  label: 'Unlink',
                  icon: Icons.link_off,
                  isDestructive: true,
                  onPressed: (_) => controller.unlinkElementTemplate(element),
                ),
              ],
            ),
          ],
        ),
      ];
    }

    final upgrade = controller.findTemplateUpgrade(element);
    final headerActions = <BpmnPropertyAction>[
      if (upgrade != null)
        BpmnPropertyAction(
          id: 'upgradeTemplate',
          label: 'Upgrade to v${upgrade.version}',
          icon: Icons.system_update_alt,
          isPrimary: true,
          onPressed: (_) => controller.upgradeElementTemplate(element, upgrade),
        ),
      BpmnPropertyAction(
        id: 'changeTemplate',
        label: 'Change',
        icon: Icons.swap_horiz,
        onPressed: (ctx) => BpmnElementTemplatePicker.show(
          ctx,
          controller: controller,
          element: element,
        ),
      ),
      BpmnPropertyAction(
        id: 'unlinkTemplate',
        label: 'Unlink',
        icon: Icons.link_off,
        onPressed: (_) => controller.unlinkElementTemplate(element),
      ),
      BpmnPropertyAction(
        id: 'removeTemplate',
        label: 'Remove',
        icon: Icons.delete_outline,
        isDestructive: true,
        onPressed: (_) => controller.removeElementTemplate(element),
      ),
    ];

    final groups = <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'elementTemplate.header',
        label: 'Template',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'elementTemplate.summary',
            label: template.name,
            badgeText: template.version != null ? 'v${template.version}' : null,
            helperText: template.deprecated?.message ?? template.description,
            isWarning: template.deprecated != null,
            kind: BpmnPropertyFieldKind.actionRow,
            readOnly: controller.readOnly,
            actions: headerActions,
          ),
        ],
      ),
    ];

    // Evaluate active conditional properties and group visible properties.
    final applicator = controller.modeler.templateApplicator;
    final values = applicator.readAllValues(bo, template);
    final activeIds = computeActiveTemplateProperties(template, values);

    final fieldsByGroup = <String, List<BpmnPropertyField>>{};
    final ungrouped = <BpmnPropertyField>[];

    for (var i = 0; i < template.properties.length; i++) {
      final prop = template.properties[i];
      if (prop.type == ElementTemplatePropertyType.hidden) continue;
      final key = prop.effectiveKey(i);
      if (!activeIds.contains(key)) continue;

      final field = _buildTemplateField(
        controller: controller,
        element: element,
        template: template,
        prop: prop,
        currentVal: values[key],
        index: i,
      );

      final groupId = prop.group;
      if (groupId != null && groupId.isNotEmpty) {
        fieldsByGroup
            .putIfAbsent(groupId, () => <BpmnPropertyField>[])
            .add(field);
      } else {
        ungrouped.add(field);
      }
    }

    for (final g in template.groups) {
      final gFields = fieldsByGroup.remove(g.id);
      if (gFields == null || gFields.isEmpty) continue;
      groups.add(
        BpmnPropertyGroup(
          id: 'tpl.group.${g.id}',
          label: g.label,
          initiallyExpanded: g.openByDefault,
          fields: gFields,
        ),
      );
    }

    for (final leftover in fieldsByGroup.entries) {
      groups.add(
        BpmnPropertyGroup(
          id: 'tpl.group.${leftover.key}',
          label: leftover.key,
          fields: leftover.value,
        ),
      );
    }

    if (ungrouped.isNotEmpty) {
      groups.add(
        BpmnPropertyGroup(
          id: 'tpl.group.default',
          label: 'Template Properties',
          fields: ungrouped,
        ),
      );
    }

    return groups;
  }

  BpmnPropertyField _buildTemplateField({
    required CoimBpmnController controller,
    required DiagramShape element,
    required ElementTemplate template,
    required ElementTemplateProperty prop,
    required Object? currentVal,
    required int index,
  }) {
    final readOnly = controller.readOnly || !prop.editable;
    final fieldId = 'tpl.${prop.effectiveKey(index)}';
    final label = prop.label ?? prop.id ?? 'Property ${index + 1}';

    String? validator(Object? val) => prop.constraints?.validate(val);

    void onChanged(Object? next) {
      controller.updateElementTemplateProperty(element, template, prop, next);
    }

    if (prop.type == ElementTemplatePropertyType.boolean) {
      return BpmnPropertyField(
        id: fieldId,
        label: label,
        helperText: prop.description,
        kind: BpmnPropertyFieldKind.checkbox,
        value: currentVal == true || currentVal == 'true',
        readOnly: readOnly,
        validator: prop.constraints != null ? validator : null,
        onChanged: onChanged,
      );
    }

    if (prop.type == ElementTemplatePropertyType.dropdown) {
      return BpmnPropertyField(
        id: fieldId,
        label: label,
        helperText: prop.description,
        kind: BpmnPropertyFieldKind.dropdown,
        value: '${currentVal ?? ''}',
        readOnly: readOnly,
        options: <BpmnPropertyOption>[
          for (final c in prop.choices)
            BpmnPropertyOption(value: c.value, label: c.name),
        ],
        validator: prop.constraints != null ? validator : null,
        onChanged: onChanged,
      );
    }

    if (prop.feel == ElementTemplateFeelMode.optional ||
        prop.feel == ElementTemplateFeelMode.requiredMode) {
      return BpmnPropertyField(
        id: fieldId,
        label: label,
        helperText: prop.description,
        kind: BpmnPropertyFieldKind.feel,
        feelMode: prop.feel == ElementTemplateFeelMode.requiredMode
            ? BpmnFeelMode.always
            : BpmnFeelMode.optional,
        value: '${currentVal ?? ''}',
        readOnly: readOnly,
        validator: prop.constraints != null ? validator : null,
        onChanged: onChanged,
      );
    }

    return BpmnPropertyField(
      id: fieldId,
      label: label,
      helperText: prop.description,
      kind: prop.type == ElementTemplatePropertyType.text
          ? BpmnPropertyFieldKind.multiline
          : BpmnPropertyFieldKind.text,
      value: '${currentVal ?? ''}',
      readOnly: readOnly,
      validator: prop.constraints != null ? validator : null,
      onChanged: onChanged,
    );
  }
}
