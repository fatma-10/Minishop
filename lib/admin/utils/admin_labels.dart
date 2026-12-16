import 'package:flutter/material.dart';

// Flutter supplies these labels, including those read by screen readers.
class AdminLabels extends DefaultMaterialLocalizations {
  const AdminLabels();

  @override
  String get popupMenuLabel => 'Menu de sélection';
  @override
  String get drawerLabel => 'Menu de navigation';
  @override
  String get showMenuTooltip => 'Afficher le menu';
  @override
  String get modalBarrierDismissLabel => 'Fermer';
  @override
  String get menuDismissLabel => 'Fermer le menu';
  @override
  String get dialogLabel => 'Boîte de dialogue';
  @override
  String get alertDialogLabel => 'Confirmation';
  @override
  String get scrimLabel => 'Arrière-plan';
  @override
  String get closeButtonTooltip => 'Fermer';
  @override
  String get moreButtonTooltip => 'Plus d’options';
  @override
  String get copyButtonLabel => 'Copier';
  @override
  String get cutButtonLabel => 'Couper';
  @override
  String get pasteButtonLabel => 'Coller';
  @override
  String get selectAllButtonLabel => 'Tout sélectionner';
}

class AdminLabelsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const AdminLabelsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) async =>
      const AdminLabels();

  @override
  bool shouldReload(AdminLabelsDelegate old) => false;
}
