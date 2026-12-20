package com.facebook.react.views.image

import android.content.Context
import android.widget.ImageView

/** A stand-in for React Native's image view, which is an `ImageView` that Fresco draws in (feature spec 010, rule 18). */
class ReactImageView(context: Context) : ImageView(context)
