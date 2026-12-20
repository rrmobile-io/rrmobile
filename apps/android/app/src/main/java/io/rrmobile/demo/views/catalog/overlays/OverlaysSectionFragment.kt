package io.rrmobile.demo.views.catalog.overlays

import android.Manifest
import android.os.Bundle
import android.view.ContextMenu
import android.view.MenuItem
import android.view.View
import androidx.activity.result.contract.ActivityResultContracts
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatOvlBinding
import io.rrmobile.demo.views.catalog.components.SectionFragment

private const val KEY_STATE = "ovl_state"

/**
 * Catalog section OVL of the Views catalog: dialogs, popups, menus, sheets, pickers, tooltips
 * and snackbars. Rows OVL-01 to OVL-14 are those of the Compose catalog; OVL-V01 to OVL-V06
 * show what only Views have. Most of them are drawn in a window of their own, outside the
 * activity's view tree. Each row has a line in the page that says what happened last, so the
 * result of an overlay can still be read after it has closed.
 *
 * Each row has a layout of its own (views_cat_ovl_01 and so on). What the rows do is spread
 * over the files of this package: AlertDialogs.kt (OVL-01, OVL-V01), AppDialogs.kt (OVL-02),
 * Popups.kt (OVL-03, OVL-11, OVL-12, OVL-V06), Menus.kt (OVL-04, OVL-05, OVL-V04), Sheets.kt
 * (OVL-06, OVL-07, OVL-V03, OVL-V05), Pickers.kt (OVL-08 to OVL-10), Snackbars.kt (OVL-13,
 * OVL-14) and PlatformDialogs.kt (OVL-V02).
 *
 * An overlay that is a DialogFragment is still open after the activity is made again, and
 * reports to this fragment with a fragment result. A window the page opens itself (a popup, a
 * menu, a dialog with no fragment) closes with the page; each row's note says which is which.
 */
class OverlaysSectionFragment : SectionFragment(title = "Overlays", route = "overlays", content = R.layout.views_cat_ovl) {

    /** What the rows keep while the section's view is away and when the activity is made again. */
    private var state = Bundle()

    private var rows: OverlayRows? = null

    // OVL-14. The system's answer comes here also when the activity was made again meanwhile.
    private val cameraPermission = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        val rows = rows ?: return@registerForActivityResult
        rows.result(
            rows.binding.ovl14.ovl14Result,
            if (granted) "Camera permission: granted" else "Camera permission: not granted",
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.getBundle(KEY_STATE)?.let { state = it }
        // What the overlays that are fragments report. It arrives while the page is on the screen.
        childFragmentManager.setFragmentResultListener(OVERLAY_RESULT, this) { _, result ->
            rows?.overlayResult(result)
        }
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val rows = OverlayRows(this, ViewsCatOvlBinding.bind(content), state)
        this.rows = rows
        rows.setUpAlertDialogs()
        rows.setUpAppDialogs()
        rows.setUpPopups()
        rows.setUpMenus()
        rows.setUpCheckableMenu()
        rows.setUpModalSheets()
        rows.setUpPageSheet()
        rows.setUpDatePickers()
        rows.setUpTimePickers()
        rows.setUpWheels()
        rows.setUpTooltips()
        rows.setUpOwnTooltip()
        rows.setUpSnackbars()
        rows.setUpSystemOverlays(askForCamera = { cameraPermission.launch(Manifest.permission.CAMERA) })
        rows.setUpListDialogs()
        rows.setUpPlatformDialogs()
        rows.setUpSideSheets()
        rows.setUpContextMenus()
        rows.setUpSlidingDrawer()
        rows.setUpWindowPanel()
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        // The result lines have their texts back, and the sheets in the page their state,
        // which they tell nobody: the lines under them are written once they are laid out.
        val rows = rows ?: return
        rows.restored()
        rows.binding.root.post {
            if (rows.alive) {
                rows.showPageSheet()
                rows.showSideSheet()
            }
        }
    }

    override fun onCreateContextMenu(menu: ContextMenu, v: View, menuInfo: ContextMenu.ContextMenuInfo?) {
        super.onCreateContextMenu(menu, v, menuInfo)
        rows?.createContextMenu(menu, menuInfo)
    }

    override fun onContextItemSelected(item: MenuItem): Boolean =
        rows?.contextItemSelected(item) == true || super.onContextItemSelected(item)

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBundle(KEY_STATE, state)
    }

    override fun onDestroyView() {
        rows?.destroy()
        rows = null
        super.onDestroyView()
    }
}
