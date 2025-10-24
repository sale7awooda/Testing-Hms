import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import '../../../core/models/patients_model.dart';
import '../../../app/theme.dart';

class ActionButtonsWidget extends StatelessWidget {
  final Patient patient;
  final User? user;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ActionButtonsWidget({
    super.key,
    required this.patient,
    required this.user,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final canView = _hasPermission(user, 'view');
    final canEdit = _hasPermission(user, 'edit');
    final canDelete = _hasPermission(user, 'delete');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canView)
          Tooltip(
            message: 'view'.tr(),
            child: IconButton(
              icon: const Icon(Icons.visibility_outlined,
                  size: 18, color: AppColors.info),
              onPressed: onView,
            ),
          ),
        if (canEdit)
          Tooltip(
            message: 'edit'.tr(),
            child: IconButton(
              icon: const Icon(Icons.edit_outlined,
                  size: 18, color: AppColors.warning),
              onPressed: onEdit,
            ),
          ),
        if (canDelete)
          Tooltip(
            message: 'delete'.tr(),
            child: IconButton(
              icon: Icon(Icons.delete_outlined, size: 18, color: AppColors.error),
              onPressed: onDelete,
            ),
          ),
      ],
    );
  }

  bool _hasPermission(User? user, String action) {
    if (user == null) return false;
    return Permissions.hasAccess(user.role, 'patients', action);
  }
}