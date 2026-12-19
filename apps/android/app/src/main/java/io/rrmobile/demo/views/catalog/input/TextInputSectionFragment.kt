package io.rrmobile.demo.views.catalog.input

import android.annotation.SuppressLint
import android.database.Cursor
import android.database.MatrixCursor
import android.graphics.Rect
import android.os.Bundle
import android.text.InputFilter
import android.text.method.PasswordTransformationMethod
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.ViewTreeObserver
import android.view.inputmethod.EditorInfo
import android.widget.ArrayAdapter
import android.widget.AutoCompleteTextView
import android.widget.EditText
import android.widget.Filterable
import android.widget.MultiAutoCompleteTextView
import android.widget.TextView
import androidx.annotation.IdRes
import androidx.appcompat.widget.SearchView
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.children
import androidx.core.widget.NestedScrollView
import androidx.core.widget.doAfterTextChanged
import androidx.cursoradapter.widget.SimpleCursorAdapter
import com.google.android.material.search.SearchBar
import com.google.android.material.textfield.TextInputLayout
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatInp03Binding
import io.rrmobile.demo.databinding.ViewsCatInp06Binding
import io.rrmobile.demo.databinding.ViewsCatInp08Binding
import io.rrmobile.demo.databinding.ViewsCatInp11Binding
import io.rrmobile.demo.databinding.ViewsCatInp12Binding
import io.rrmobile.demo.databinding.ViewsCatInp13Binding
import io.rrmobile.demo.databinding.ViewsCatInp14Binding
import io.rrmobile.demo.databinding.ViewsCatInpBinding
import io.rrmobile.demo.databinding.ViewsCatInpV01Binding
import io.rrmobile.demo.databinding.ViewsCatInpV02Binding
import io.rrmobile.demo.databinding.ViewsCatInpV03Binding
import io.rrmobile.demo.databinding.ViewsCatInpV04Binding
import io.rrmobile.demo.views.catalog.components.SectionFragment
import io.rrmobile.demo.views.ui.dp
import com.google.android.material.R as MaterialR

/**
 * Catalog section INP: every way a View app takes typed text. Rows INP-01 to INP-14, as in the
 * Compose catalog, and INP-V01 to INP-V04 for the fields only Views have. Every value on this
 * screen is fake.
 *
 * Every row is written in XML, one layout file a row (`views_cat_inp_01.xml` and so on): the
 * class of a field, its input type, its hint and its autofill hints are what a recorder reads to
 * decide what to mask, and the XML is where they are. The code here is what XML cannot say: the
 * filters, watchers and transformation methods, the lists of the fields that suggest, and what
 * the buttons do.
 *
 * Every field has an ID of its own, so it keeps its text when the screen is made again.
 */
class TextInputSectionFragment : SectionFragment(title = "Text input", route = "input", content = R.layout.views_cat_inp) {

    /** How often the end icon of INP-01 and of INP-02 was pressed. No view saves this by itself. */
    private var endIconPresses = IntArray(2)

    /**
     * Whether the field of INP-V03 shows its error. The field saves its error too, but it puts it
     * back a moment after it is made, and loses it when the screen is made twice in a row.
     */
    private var errorShown = false

    private var binding: ViewsCatInpBinding? = null

    /** Hear when the focus moves to another field, and when a field grows. See [keepFocusAboveKeyboard]. */
    private var focusListener: ViewTreeObserver.OnGlobalFocusChangeListener? = null
    private var layoutListener: ViewTreeObserver.OnGlobalLayoutListener? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.getIntArray(KEY_END_ICON_PRESSES)?.let { endIconPresses = it }
        errorShown = savedInstanceState?.getBoolean(KEY_ERROR_SHOWN) == true
        // A search made on the search screen comes back here, once this screen is in front again.
        parentFragmentManager.setFragmentResultListener(SearchScreenFragment.RESULT, this) { _, result ->
            val kind = result.getString(SearchScreenFragment.RESULT_KIND)?.let(SearchBarKind::valueOf)
            showSearch(kind, result.getString(SearchScreenFragment.RESULT_QUERY).orEmpty())
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putIntArray(KEY_END_ICON_PRESSES, endIconPresses)
        outState.putBoolean(KEY_ERROR_SHOWN, errorShown)
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatInpBinding.bind(content).also { binding = it }
        keepFocusAboveKeyboard(content)
        with(binding.inp01) {
            setUpFieldVariants(0, inp01IconsLayout, inp01IconsResult, inp01ErrorLayout)
            inp01IconsLayout.nameEndIcon(R.id.inp_01_icons_end)
            inp01ClearLayout.nameEndIcon(R.id.inp_01_clear_button)
        }
        with(binding.inp02) {
            setUpFieldVariants(1, inp02IconsLayout, inp02IconsResult, inp02ErrorLayout)
            inp02IconsLayout.nameEndIcon(R.id.inp_02_icons_end)
            inp02ClearLayout.nameEndIcon(R.id.inp_02_clear_button)
        }
        setUpFiltersAndWatchers(binding.inp03)
        binding.inp04.inp04ToggleLayout.nameEndIcon(R.id.inp_04_toggle_button)
        setUpActionKeys(binding.inp06)
        scrollInsideThePage(binding.inp07.inp07Note)
        setUpTransformations(binding.inp08)
        setUpCursorAndSelection(binding.inp11, content)
        setUpSearchBars(binding.inp12)
        setUpSearchScreen(binding.inp13)
        setUpDropdowns(binding.inp14)
        setUpSuggestions(binding.inpV01)
        setUpSearchViews(binding.inpV02)
        setUpError(binding.inpV03)
        setUpChips(binding.inpV04)
    }

    override fun onDestroyView() {
        binding?.root?.viewTreeObserver?.let { observer ->
            observer.removeOnGlobalFocusChangeListener(focusListener)
            observer.removeOnGlobalLayoutListener(layoutListener)
        }
        focusListener = null
        layoutListener = null
        binding = null
        super.onDestroyView()
    }

    /**
     * Keeps the field that has the focus above the keyboard. The page makes room for the keyboard
     * at its end, and still reaches behind the keyboard, so nothing scrolls a field up from there
     * by itself. This scrolls to the field when the keyboard opens, when the focus moves on, as
     * the Next key does, and when the field grows while it is typed in.
     */
    private fun keepFocusAboveKeyboard(page: View) {
        fun scrollToFocus() {
            val keyboardOpen = ViewCompat.getRootWindowInsets(page)?.isVisible(WindowInsetsCompat.Type.ime()) == true
            val field = page.findFocus()
            val scroll = generateSequence(page.parent) { it.parent }.filterIsInstance<NestedScrollView>().firstOrNull()
            if (!keyboardOpen || field == null || field === page || scroll == null) return
            val bounds = Rect(0, 0, field.width, field.height)
            scroll.offsetDescendantRectToMyCoords(field, bounds)
            // What the keyboard leaves of the page ends where the page's own padding starts.
            val hidden = bounds.bottom + page.context.dp(24) - (scroll.scrollY + scroll.height - scroll.paddingBottom)
            if (hidden > 0) scroll.smoothScrollBy(0, hidden)
        }
        ViewCompat.setOnApplyWindowInsetsListener(page) { _, insets ->
            // After the page has made its room for the keyboard.
            page.post(::scrollToFocus)
            insets
        }
        focusListener = ViewTreeObserver.OnGlobalFocusChangeListener { _, _ -> page.post(::scrollToFocus) }
            .also(page.viewTreeObserver::addOnGlobalFocusChangeListener)
        layoutListener = ViewTreeObserver.OnGlobalLayoutListener(::scrollToFocus)
            .also(page.viewTreeObserver::addOnGlobalLayoutListener)
    }

    // INP-01 and INP-02

    /** What the filled and the outlined row do alike: the end icon counts, and the error follows the text. */
    private fun setUpFieldVariants(
        row: Int,
        icons: TextInputLayout,
        iconsResult: TextView,
        error: TextInputLayout,
    ) {
        fun showPresses() {
            iconsResult.text = "End icon pressed ${endIconPresses[row]} times"
        }
        icons.setEndIconOnClickListener {
            endIconPresses[row]++
            showPresses()
        }
        showPresses()

        // An order code has 6 characters. Until it has, the layout shows an error and its icon.
        fun showError(code: CharSequence?) {
            error.error = if ((code?.length ?: 0) < 6) "Enter all 6 characters" else null
        }
        error.editText?.doAfterTextChanged(::showError)
        showError(error.editText?.text)
    }

    // INP-03

    private fun setUpFiltersAndWatchers(row: ViewsCatInp03Binding) {
        row.inp03Digits.doAfterTextChanged { row.inp03DigitsStored.text = stored(it) }

        row.inp03Phone.addTextChangedListener(PhoneNumberWatcher())
        row.inp03Phone.doAfterTextChanged { row.inp03PhoneStored.text = stored(it) }

        // A filter looks at every change before it is stored. This one stores capitals.
        row.inp03Caps.filters = arrayOf(InputFilter.AllCaps())
        row.inp03Caps.doAfterTextChanged { row.inp03CapsStored.text = stored(it) }
    }

    private fun stored(text: CharSequence?): String = "Stored text: “${text ?: ""}”"

    // INP-06

    /** Every field of INP-06 says which action key was pressed on it. */
    private fun setUpActionKeys(row: ViewsCatInp06Binding) {
        val fields = listOf(
            row.inp06Text to "text",
            row.inp06CapWords to "textCapWords",
            row.inp06CapCharacters to "textCapCharacters",
            row.inp06Email to "textEmailAddress",
            row.inp06Number to "number",
            row.inp06Decimal to "numberDecimal",
            row.inp06Signed to "numberSigned",
            row.inp06Phone to "phone",
            row.inp06Uri to "textUri",
            row.inp06PersonName to "textPersonName",
            row.inp06PostalAddress to "textPostalAddress",
            row.inp06Password to "textPassword",
            row.inp06VisiblePassword to "textVisiblePassword",
            row.inp06NumberPassword to "numberPassword",
            row.inp06WebPassword to "textWebPassword",
            row.inp06NoSuggestions to "textNoSuggestions",
            row.inp06Date to "date",
            row.inp06Time to "time",
        )
        fields.forEach { (field, inputType) ->
            field.setOnEditorActionListener { _, action, _ ->
                val key = when (action) {
                    EditorInfo.IME_ACTION_NEXT -> "Next"
                    EditorInfo.IME_ACTION_DONE -> "Done"
                    EditorInfo.IME_ACTION_GO -> "Go"
                    EditorInfo.IME_ACTION_SEND -> "Send"
                    EditorInfo.IME_ACTION_SEARCH -> "Search"
                    else -> return@setOnEditorActionListener false
                }
                row.inp06LastAction.text = "Last action key pressed: $key on the $inputType field"
                // Next and Done do their own work: the next field, or the keyboard closes. The
                // other keys do nothing by themselves, so they close the keyboard here.
                val handled = action != EditorInfo.IME_ACTION_NEXT && action != EditorInfo.IME_ACTION_DONE
                if (handled) hideKeyboard(field)
                handled
            }
        }
    }

    // INP-07

    /**
     * Lets a field that is taller than its box scroll its own text. Without this the page takes
     * every vertical drag, also one that starts on the field.
     */
    @SuppressLint("ClickableViewAccessibility") // The listener only watches; the field handles the touch itself.
    private fun scrollInsideThePage(field: EditText) {
        field.setOnTouchListener { view, event ->
            if (view.hasFocus() && (view.canScrollVertically(1) || view.canScrollVertically(-1))) {
                val ended = event.actionMasked == MotionEvent.ACTION_UP || event.actionMasked == MotionEvent.ACTION_CANCEL
                view.parent.requestDisallowInterceptTouchEvent(!ended)
            }
            false
        }
    }

    // INP-08

    private fun setUpTransformations(row: ViewsCatInp08Binding) {
        // The input type of this field is plain text: only the transformation method hides it.
        row.inp08Password.transformationMethod = PasswordTransformationMethod.getInstance()

        row.inp08Card.transformationMethod = CardGroupingTransformation(gap = requireContext().dp(8))
        row.inp08Card.doAfterTextChanged { card ->
            row.inp08CardStored.text = "Stored value has ${card?.length ?: 0} digits and no spaces"
        }
    }

    // INP-11

    private fun setUpCursorAndSelection(row: ViewsCatInp11Binding, page: View) {
        val field = row.inp11Field
        fun showState() {
            val focused = field.hasFocus()
            val start = field.selectionStart
            val end = field.selectionEnd
            row.inp11Dot.isActivated = focused
            row.inp11Status.text = (if (focused) "Focused" else "Not focused") +
                if (start == end) " · cursor at $start" else " · selected $start to $end"
        }
        val selection = SelectionWatcher(::showState)
        field.text?.let(selection::attach)
        field.doAfterTextChanged { text ->
            text?.let(selection::attach)
            showState()
        }
        field.setOnFocusChangeListener { _, _ -> showState() }
        showState()

        row.inp11SelectAll.setOnClickListener {
            field.requestFocus()
            field.selectAll()
            WindowCompat.getInsetsController(requireActivity().window, field).show(WindowInsetsCompat.Type.ime())
        }
        // The page itself takes the focus. clearFocus() would give it to the first field on the screen.
        row.inp11ClearFocus.setOnClickListener {
            page.requestFocus()
            hideKeyboard(page)
        }
    }

    // INP-12 and INP-13

    private fun setUpSearchBars(row: ViewsCatInp12Binding) {
        // A tap on a bar opens the search screen with that bar, and the search opens on it.
        SearchBarKind.entries.forEach { kind ->
            val bar = searchBar(row, kind)
            bar.setOnClickListener {
                navigator.open(SearchScreenFragment.newInstance(kind, query = bar.text.toString(), expand = true))
            }
        }
        fun pressed(button: String) {
            row.inp12Result.text = "Last button pressed: $button"
        }
        listOf(row.inp12SearchBar, row.inp12AppBarToolbar).forEach { toolbar ->
            toolbar.setNavigationOnClickListener { pressed("Menu") }
            toolbar.setOnMenuItemClickListener { item ->
                pressed(item.title.toString())
                true
            }
        }
    }

    private fun searchBar(row: ViewsCatInp12Binding, kind: SearchBarKind): SearchBar = when (kind) {
        SearchBarKind.Standard -> row.inp12SearchBar
        SearchBarKind.WithText -> row.inp12Text
        SearchBarKind.Outlined -> row.inp12Outlined
        SearchBarKind.AppBar -> row.inp12AppBar
        SearchBarKind.Centered -> row.inp12Centered
    }

    private fun setUpSearchScreen(row: ViewsCatInp13Binding) {
        row.inp13Open.setOnClickListener { navigator.open(SearchScreenFragment.newInstance(SearchBarKind.Standard)) }
        row.inp13OpenAppBar.setOnClickListener { navigator.open(SearchScreenFragment.newInstance(SearchBarKind.AppBar)) }
    }

    /** A search was made on the search screen: the bar it was opened from, if any, shows it. */
    private fun showSearch(kind: SearchBarKind?, query: String) {
        val binding = binding ?: return
        if (kind != null) searchBar(binding.inp12, kind).setText(query)
        binding.inp13.inp13Result.text = "Last search: “$query”"
    }

    // INP-14

    private fun setUpDropdowns(row: ViewsCatInp14Binding) {
        row.inp14ReadOnlyLayout.nameEndIcon(R.id.inp_14_read_only_arrow)
        row.inp14EditableLayout.nameEndIcon(R.id.inp_14_editable_arrow)
        // A field with a list filters the list by its text, also when the text is the choice
        // made before or comes back when the screen is made again: the menu would then offer
        // only that choice. The read-only field always offers every choice.
        row.inp14ReadOnly.doAfterTextChanged { (row.inp14ReadOnly.adapter as? Filterable)?.filter?.filter(null) }
        listOf(row.inp14ReadOnly to "Size", row.inp14Editable to "Country").forEach { (field, name) ->
            field.setOnItemClickListener { list, _, position, _ ->
                row.inp14Result.text = "Last choice: $name, ${list.getItemAtPosition(position)}"
            }
        }
    }

    // INP-V01

    private fun setUpSuggestions(row: ViewsCatInpV01Binding) {
        val fabrics = resources.getStringArray(R.array.views_cat_inp_fabrics)
        val fields: List<AutoCompleteTextView> =
            listOf(row.inpV01Platform, row.inpV01Appcompat, row.inpV01MultiPlatform, row.inpV01MultiAppcompat)
        fields.forEach { field ->
            field.setAdapter(ArrayAdapter(requireContext(), android.R.layout.simple_dropdown_item_1line, fabrics))
            // A field for several values completes the word after the last comma.
            if (field is MultiAutoCompleteTextView) field.setTokenizer(MultiAutoCompleteTextView.CommaTokenizer())
            field.setOnItemClickListener { list, _, position, _ ->
                row.inpV01Result.text = "Last suggestion picked: ${list.getItemAtPosition(position)}"
            }
        }
    }

    // INP-V02

    private fun setUpSearchViews(row: ViewsCatInpV02Binding) {
        fun sent(query: String?) {
            row.inpV02Result.text = "Last search sent: “${query.orEmpty()}”"
        }
        val appCompat = mapOf(
            row.inpV02Iconified to R.id.inp_v02_iconified_field,
            row.inpV02Expanded to R.id.inp_v02_expanded_field,
            row.inpV02Submit to R.id.inp_v02_submit_field,
            row.inpV02Suggestions to R.id.inp_v02_suggestions_field,
        )
        appCompat.forEach { (searchView, fieldId) ->
            searchView.nameTextField(fieldId)
            searchView.setOnQueryTextListener(object : SearchView.OnQueryTextListener {
                override fun onQueryTextSubmit(query: String?): Boolean {
                    sent(query)
                    searchView.clearFocus()
                    return true
                }

                override fun onQueryTextChange(newText: String?): Boolean = false
            })
        }
        row.inpV02Submit.isSubmitButtonEnabled = true
        // The query a made-again screen had comes back after this and replaces it.
        row.inpV02Submit.setQuery("linen", false)
        setUpSearchSuggestions(row.inpV02Suggestions)

        row.inpV02Platform.nameTextField(R.id.inp_v02_platform_field)
        row.inpV02Platform.setOnQueryTextListener(object : android.widget.SearchView.OnQueryTextListener {
            override fun onQueryTextSubmit(query: String?): Boolean {
                sent(query)
                row.inpV02Platform.clearFocus()
                return true
            }

            override fun onQueryTextChange(newText: String?): Boolean = false
        })
    }

    /** A SearchView takes its suggestions from a cursor. This one holds the searches that match what is typed. */
    private fun setUpSearchSuggestions(searchView: SearchView) {
        val searches = resources.getStringArray(R.array.views_cat_inp_searches)
        fun matching(typed: CharSequence?): Cursor = MatrixCursor(arrayOf("_id", SUGGESTION)).apply {
            searches.filter { it.contains(typed?.trim() ?: "", ignoreCase = true) }
                .forEachIndexed { index, search -> addRow(arrayOf<Any>(index, search)) }
        }
        val adapter = SimpleCursorAdapter(
            requireContext(),
            R.layout.views_cat_inp_v02_suggestion,
            matching(searchView.query),
            arrayOf(SUGGESTION),
            intArrayOf(R.id.inp_v02_suggestion),
            0,
        )
        adapter.setFilterQueryProvider(::matching)
        searchView.suggestionsAdapter = adapter
        // The field of a SearchView waits for two letters; this one suggests from the first.
        searchView.textField()?.threshold = 1
        searchView.setOnSuggestionListener(object : SearchView.OnSuggestionListener {
            override fun onSuggestionSelect(position: Int): Boolean = false

            override fun onSuggestionClick(position: Int): Boolean {
                val cursor = adapter.getItem(position) as Cursor
                searchView.setQuery(cursor.getString(cursor.getColumnIndexOrThrow(SUGGESTION)), true)
                return true
            }
        })
    }

    // INP-V03

    private fun setUpError(row: ViewsCatInpV03Binding) {
        val field = row.inpV03Field
        if (errorShown) field.error = FIELD_ERROR
        fun showState() {
            errorShown = field.error != null
            val state = field.error?.let { "Error: “$it”" } ?: "Error: none"
            if (row.inpV03Status.text.toString() != state) row.inpV03Status.text = state
        }
        // The message shows in a popup while the field has the focus, so the button gives it the focus.
        row.inpV03Set.setOnClickListener {
            field.requestFocus()
            field.error = FIELD_ERROR
        }
        row.inpV03Clear.setOnClickListener { field.error = null }

        // A field has no listener for its error, and it drops the error by itself when a key is
        // pressed. The icon in the field changes with the error, which asks for a layout, so the
        // line follows the layouts.
        val onLayout = ViewTreeObserver.OnGlobalLayoutListener(::showState)
        field.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(view: View) = view.viewTreeObserver.addOnGlobalLayoutListener(onLayout)

            override fun onViewDetachedFromWindow(view: View) = view.viewTreeObserver.removeOnGlobalLayoutListener(onLayout)
        })
        if (field.isAttachedToWindow) field.viewTreeObserver.addOnGlobalLayoutListener(onLayout)
    }

    // INP-V04

    private fun setUpChips(row: ViewsCatInpV04Binding) {
        val chips = RecipientChipsWatcher(requireContext())
        row.inpV04To.addTextChangedListener(chips)
        row.inpV04To.doAfterTextChanged { row.inpV04Stored.text = stored(it) }
        row.inpV04To.text?.let(chips::afterTextChanged)
    }

    // Helpers

    private fun hideKeyboard(view: View) {
        WindowCompat.getInsetsController(requireActivity().window, view).hide(WindowInsetsCompat.Type.ime())
    }

    /**
     * A TextInputLayout makes its end icon itself, under an ID of Material's that every field
     * shares. This gives the button an ID of the row's, which a test can press, and which keeps
     * its state apart from the other fields' when the screen is made again.
     */
    private fun TextInputLayout.nameEndIcon(@IdRes id: Int) {
        findViewById<View>(MaterialR.id.text_input_end_icon)?.id = id
    }

    /** The text field inside a SearchView, of AppCompat or of the platform. */
    private fun ViewGroup.textField(): AutoCompleteTextView? {
        children.forEach { child ->
            if (child is AutoCompleteTextView) return child
            if (child is ViewGroup) child.textField()?.let { return it }
        }
        return null
    }

    /**
     * A SearchView makes its text field itself, under an ID that every SearchView shares. This
     * gives the field an ID of the row's, so each one keeps its own text when the screen is made
     * again.
     */
    private fun ViewGroup.nameTextField(@IdRes id: Int) {
        textField()?.id = id
    }

    private companion object {
        const val KEY_END_ICON_PRESSES = "endIconPresses"
        const val KEY_ERROR_SHOWN = "errorShown"
        const val FIELD_ERROR = "Enter a full email address"

        /** The column of the suggestions' cursor that holds the text. */
        const val SUGGESTION = "suggestion"
    }
}
