package com.vlnabatov.alabaster.extensions.annotation

import com.intellij.lang.annotation.AnnotationHolder
import com.intellij.lang.annotation.Annotator
import com.intellij.lang.annotation.HighlightSeverity.INFORMATION
import com.intellij.openapi.editor.DefaultLanguageHighlighterColors.FUNCTION_DECLARATION
import com.intellij.openapi.editor.colors.TextAttributesKey
import com.intellij.openapi.project.PossiblyDumbAware
import com.intellij.psi.PsiElement
import com.intellij.psi.PsiNameIdentifierOwner

/**
 * Alabaster annotations for the languages supplied by the ReasonML plugin
 * (`OCaml`, `Reason`, `Rescript`, `OCamlP4`).
 *
 * The class deliberately uses only platform PSI APIs and class names: it must
 * load even when the ReasonML plugin is absent, and must not create a hard
 * dependency on `com.reason` classes for the plugin verifier.
 */
class ReasonAnnotator : Annotator, PossiblyDumbAware {

    override fun annotate(element: PsiElement, holder: AnnotationHolder) {
        val parent = element.parent as? PsiNameIdentifierOwner ?: return
        if (parent.nameIdentifier !== element) return

        val className = parent.javaClass.simpleName
        try {
            when {
                className.contains("Function") ->
                    holder.newSilentAnnotation(INFORMATION)
                        .textAttributes(FUNCTION_DECLARATION)
                        .create()

                className.contains("Type") || className.contains("Variant") -> {
                    val key = TextAttributesKey.find("REASONML_TYPE_ARGUMENT")
                        ?: TextAttributesKey.find("TYPE_PARAMETER_NAME_ATTRIBUTES")
                    if (key != null) {
                        holder.newSilentAnnotation(INFORMATION)
                            .textAttributes(key)
                            .create()
                    }
                }
            }
        } catch (_: Throwable) {
            /* Never let highlighting break the language plugin. */
        }
    }
}
