import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/widgets/cutting_mat.dart';
import '../providers/id_photo_view_model.dart';
import '../views/id_analysis_view.dart';
import '../views/id_capture_view.dart';
import '../views/id_check_view.dart';
import '../views/id_country_view.dart';
import '../views/id_document_view.dart';
import '../views/id_export_view.dart';
import '../views/id_intro_view.dart';
import '../views/id_preview_view.dart';
import '../views/id_sheet_view.dart';
import '../widgets/id_widgets.dart';

/// "Photo d'identité": one route, one screen per step. System back goes to
/// the previous step with choices kept; from the intro it leaves.
///
/// No ads anywhere in this module.
class IdPhotoPage extends ConsumerWidget {
  const IdPhotoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(idPhotoViewModelProvider.select((s) => s.step));

    void back() {
      if (!ref.read(idPhotoViewModelProvider.notifier).back()) {
        context.popOrGoHome();
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        body: CuttingMat(
          child: SafeArea(
            child: ContentWidthLimiter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (step.progress != null && step != IdStep.analysis)
                    IdStepHeader(step: step, onBack: back),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: MediaQuery.of(context).disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      child: KeyedSubtree(
                        key: ValueKey(step),
                        child: switch (step) {
                          IdStep.intro => IdIntroView(onExit: back),
                          IdStep.country => const IdCountryView(),
                          IdStep.document => const IdDocumentView(),
                          IdStep.capture => const IdCaptureView(),
                          IdStep.analysis => const IdAnalysisView(),
                          IdStep.check => const IdCheckView(),
                          IdStep.preview => const IdPreviewView(),
                          IdStep.sheet => const IdSheetView(),
                          IdStep.export => const IdExportView(),
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
