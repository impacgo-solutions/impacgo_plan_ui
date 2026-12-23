import 'package:flutter/material.dart';

import '../../data/plan_core.dart';
import 'record_page.dart';

/// Opens a to-do item as a nested screen; Back returns to the to-do list.
void openTodo(BuildContext context, EntityDef def, String code) => openRecordPage(context, def, code);
