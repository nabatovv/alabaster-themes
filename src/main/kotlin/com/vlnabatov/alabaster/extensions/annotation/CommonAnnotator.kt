package com.vlnabatov.alabaster.extensions.annotation

import com.intellij.lang.Language
import com.intellij.lang.annotation.AnnotationHolder
import com.intellij.lang.annotation.Annotator
import com.intellij.lang.annotation.HighlightSeverity.INFORMATION
import com.intellij.openapi.editor.DefaultLanguageHighlighterColors.BRACES
import com.intellij.openapi.editor.DefaultLanguageHighlighterColors.FUNCTION_DECLARATION
import com.intellij.openapi.editor.DefaultLanguageHighlighterColors.NUMBER
import com.intellij.openapi.project.PossiblyDumbAware
import com.intellij.psi.PsiElement
import com.intellij.psi.PsiNameIdentifierOwner
import com.intellij.psi.tree.IElementType
import com.vlnabatov.alabaster.annotateSeparationMarks
import java.util.concurrent.ConcurrentHashMap

/**
 * Platform-only implementation of the shared Alabaster annotator.
 *
 * It deliberately has no dependency on Clojure or on any optional language
 * plugin: the class is registered globally, so it must load in every IDE,
 * including IntelliJ IDEA without PHP/Scala/other plugins installed.
 */
class CommonAnnotator : Annotator, PossiblyDumbAware {

    private enum class Kind { STRING, NUMBER }

    override fun annotate(element: PsiElement, holder: AnnotationHolder) {
        if (isDedicatedLanguage(element)) return
        val node = element.node ?: return
        if (node.firstChildNode != null) return

        try {
            val elementType = node.elementType
            val text = element.text
            when {
                isFunctionDeclarationName(element) ->
                    holder.newSilentAnnotation(INFORMATION)
                        .textAttributes(FUNCTION_DECLARATION)
                        .create()

                text.lowercase() in constantValues ->
                    holder.newSilentAnnotation(INFORMATION)
                        .textAttributes(NUMBER)
                        .create()

                tokenKind(elementType) == Kind.STRING ->
                    annotateString(element, text, holder)

                tokenKind(elementType) == Kind.NUMBER && numericLiteral.matches(text) ->
                    holder.newSilentAnnotation(INFORMATION)
                        .textAttributes(NUMBER)
                        .create()
            }
        } catch (_: Throwable) {
            /* Annotations must never break highlighting. */
        }
    }

    private fun annotateString(element: PsiElement, text: String, holder: AnnotationHolder) {
        val opening = quotationMarkRun(text, true)
        val closing = quotationMarkRun(text, false)
        if (opening > 0 && closing > 0 && opening + closing < text.length) {
            annotateSeparationMarks(element, holder, BRACES, opening, closing)
        }
    }

    private fun quotationMarkRun(text: String, fromStart: Boolean): Int {
        if (text.isEmpty()) return 0
        val quote = text[if (fromStart) 0 else text.length - 1]
        if (quote != '\'' && quote != '"' && quote != '`') return 0
        var run = 0
        while (run < text.length &&
            text[if (fromStart) run else text.length - 1 - run] == quote
        ) {
            run++
        }
        return run
    }

    private fun isFunctionDeclarationName(element: PsiElement): Boolean {
        val parent = element.parent as? PsiNameIdentifierOwner ?: return false
        if (parent.nameIdentifier !== element) return false
        val className = parent.javaClass.simpleName
        return declarationClass.containsMatchIn(className) &&
            !invocationClass.containsMatchIn(className)
    }

    private fun tokenKind(type: IElementType): Kind? =
        tokenKinds[type] ?: run {
            val name = type.toString().uppercase()
            val kind = when {
                stringToken.containsMatchIn(name) -> Kind.STRING
                numberToken.containsMatchIn(name) -> Kind.NUMBER
                else -> null
            }
            if (kind != null) tokenKinds[type] = kind
            kind
        }

    private fun isDedicatedLanguage(element: PsiElement): Boolean {
        var language: Language? = element.language
        while (language != null) {
            if (language.id in dedicatedLanguages) return true
            language = language.baseLanguage
        }
        return false
    }

    companion object {
        private val constantValues = setOf(
            "true", "false", "null", "nil", "undefined", "nan", "infinity", "none",
        )

        /** Languages that ship a dedicated Alabaster annotator. */
        private val dedicatedLanguages = setOf(
            "JAVA", "kotlin", "Clojure", "go", "JavaScript", "XML",
        )

        private val numericLiteral = Regex(
            """(?i)^[-+]?(?:0x[0-9a-f_]+|0b[01_]+|0o[0-7_]+|(?:\d[\d_]*(?:\.\d[\d_]*)?|\.\d[\d_]*)(?:[eE][-+]?\d+)?)(?:[a-z]{0,10})?$"""
        )

        private val stringToken = Regex(
            """(?i)STRING|^(?:CHAR|CHARACTER)_?(?:LITERAL|LIT)$"""
        )

        private val numberToken = Regex(
            """(?i)NUMBER|NUMERIC|(?:^|_)(?:INT|INTEGER|FLOAT|DOUBLE|DECIMAL|HEX|OCTAL|BINARY|RATIONAL|LONG|BIGINT|BIGDECIMAL|REAL|NUM|U?INT(?:8|16|32|64|128)|F(?:32|64))(?:_|$)|(?:INT|INTEGER|FLOAT|DOUBLE|DECIMAL|NUMERIC|HEX|OCTAL|BINARY|LONG)(?:LITERAL|LIT|CONST|NUMBER|TOKEN)"""
        )

        private val declarationClass = Regex(
            """(Function|Method|Func|Routine|Procedure|Sub|Fn|Def)(?![a-z])"""
        )

        private val invocationClass = Regex(
            """(Call|Reference|Invocation|Expression|Usage|Type)(?![a-z])"""
        )

        private val tokenKinds = ConcurrentHashMap<IElementType, Kind>()
    }
}
