package com.example.rrmobile.internal;

import android.view.View;

import androidx.compose.runtime.collection.MutableVector;
import androidx.compose.ui.layout.LayoutInfo;
import androidx.compose.ui.node.LayoutNode;
import androidx.compose.ui.platform.AndroidComposeView;
import androidx.compose.ui.semantics.SemanticsConfiguration;

import java.util.List;

/**
 * The one place that touches Compose's internal classes.
 *
 * Compose's public API reaches only the views that have semantics, and gives
 * no way down the layout tree. LayoutNode and AndroidComposeView are internal
 * in Kotlin but public in bytecode, so this file is Java: it can name them
 * without suppressing Kotlin's visibility checks. Everything it returns is a
 * public Compose type.
 *
 * Checked against Compose UI 1.13.1. A Compose release that moves these
 * members breaks this file and nothing else; callers catch the LinkageError.
 *
 * Not part of the SDK's API, although Java has to make it public.
 */
public final class ComposeInternals {
    private ComposeInternals() {}

    /** True for the Android view that hosts a Compose tree. */
    public static boolean isComposeRoot(View view) {
        return view instanceof AndroidComposeView;
    }

    /** The root layout node of a Compose host view. */
    public static LayoutInfo rootOf(View composeRoot) {
        return ((AndroidComposeView) composeRoot).getRoot();
    }

    /** Adds the node's children to {@code out}, from back to front. */
    public static void childrenOf(LayoutInfo node, List<LayoutInfo> out) {
        MutableVector<LayoutNode> children = ((LayoutNode) node).getZSortedChildren();
        Object[] content = children.content;
        int size = children.getSize();
        for (int i = 0; i < size; i++) {
            out.add((LayoutNode) content[i]);
        }
    }

    /** The Android view an {@code AndroidView} composable shows. Null for every other node. */
    public static View interopViewOf(LayoutInfo node) {
        return ((LayoutNode) node).getInteropView();
    }

    /**
     * False in an app whose code was shrunk and renamed, where a class name no longer says
     * which library the class came from.
     */
    public static boolean classNamesIntact() {
        return LayoutNode.class.getName().startsWith("androidx.compose.");
    }

    /** The node's own semantics, not merged with its children's. Null when it has none. */
    public static SemanticsConfiguration semanticsOf(LayoutInfo node) {
        return ((LayoutNode) node).getSemanticsConfiguration();
    }
}
