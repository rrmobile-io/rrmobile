package io.rrmobile.reactnative.record

import com.facebook.react.bridge.ReadableArray
import com.facebook.react.module.annotations.ReactModule
import com.facebook.react.uimanager.ThemedReactContext
import com.facebook.react.uimanager.ViewManagerDelegate
import com.facebook.react.uimanager.annotations.ReactProp
import com.facebook.react.viewmanagers.RRMobileMarkerViewManagerDelegate
import com.facebook.react.viewmanagers.RRMobileMarkerViewManagerInterface
import com.facebook.react.views.view.ReactViewGroup
import com.facebook.react.views.view.ReactViewManager

/**
 * The Fabric component `RRMobileMarkerView` (src/native/RRMobileMarkerViewNativeComponent.ts).
 *
 * It is React Native's own view manager of `View` with two more props, `marker` and `imageUrl`, so that every prop
 * and style of a `View` works on a marker as it does on a `View`.
 */
@ReactModule(name = RRMobileMarkerViewManager.NAME)
class RRMobileMarkerViewManager :
    ReactViewManager(),
    RRMobileMarkerViewManagerInterface<ReactViewGroup> {
    private val delegate = Delegate(this)

    override fun getName(): String = NAME

    override fun createViewInstance(context: ThemedReactContext): ReactViewGroup = RRMobileMarkerView(context)

    override fun getDelegate(): ViewManagerDelegate<ReactViewGroup> = delegate

    @ReactProp(name = "marker")
    override fun setMarker(
        view: ReactViewGroup,
        value: String?,
    ) {
        (view as? RRMobileMarkerView)?.setMarker(value)
    }

    @ReactProp(name = "imageUrl")
    override fun setImageUrl(
        view: ReactViewGroup,
        value: String?,
    ) {
        (view as? RRMobileMarkerView)?.setImageUrl(value)
    }

    override fun prepareToRecycleView(
        reactContext: ThemedReactContext,
        view: ReactViewGroup,
    ): ReactViewGroup? {
        (view as? RRMobileMarkerView)?.setMarker(null)
        (view as? RRMobileMarkerView)?.setImageUrl(null)
        return super.prepareToRecycleView(reactContext, view)
    }

    /**
     * The generated delegate sets `marker` and `imageUrl`. Every other prop is one of `View`'s, which the delegate
     * of React Native's own [ReactViewManager] sets, as it does for a `View`. The generated delegate
     * alone would set only the props every view has, and drop such props of `View` as `overflow`
     * and the border's width and color.
     */
    private class Delegate(
        manager: RRMobileMarkerViewManager,
    ) : RRMobileMarkerViewManagerDelegate<ReactViewGroup, RRMobileMarkerViewManager>(manager) {
        private val views = PlainViewManager().viewDelegate()

        override fun setProperty(
            view: ReactViewGroup,
            propName: String,
            value: Any?,
        ) {
            if (propName == "marker" ||
                propName == "imageUrl"
            ) {
                super.setProperty(view, propName, value)
            } else {
                views.setProperty(view, propName, value)
            }
        }

        override fun receiveCommand(
            view: ReactViewGroup,
            commandName: String,
            args: ReadableArray,
        ) {
            views.receiveCommand(view, commandName, args)
        }
    }

    /** React Native's manager of `View`, for its delegate. */
    private class PlainViewManager : ReactViewManager() {
        fun viewDelegate(): ViewManagerDelegate<ReactViewGroup> = getDelegate()
    }

    companion object {
        const val NAME = "RRMobileMarkerView"
    }
}
