package dev.quanta.quanta_app

import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.common.model.DownloadConditions
import com.google.mlkit.nl.translate.TranslateLanguage
import com.google.mlkit.nl.translate.Translation
import com.google.mlkit.nl.translate.Translator
import com.google.mlkit.nl.translate.TranslatorOptions

/** On-device translation through ML Kit; each language pair's model is downloaded once. */
internal class KoreanTranslator {
    private val translators = mutableMapOf<String, Translator>()

    fun translateAll(texts: List<String>, from: String, to: String): Task<List<String>> {
        val translator = translators.getOrPut("$from>$to") {
            Translation.getClient(
                TranslatorOptions.Builder()
                    .setSourceLanguage(language(from))
                    .setTargetLanguage(language(to))
                    .build(),
            )
        }
        return translator.downloadModelIfNeeded(DownloadConditions.Builder().build())
            .onSuccessTask { Tasks.whenAllSuccess<String>(texts.map(translator::translate)) }
    }

    fun close() {
        translators.values.forEach(Translator::close)
        translators.clear()
    }

    private fun language(tag: String): String =
        requireNotNull(TranslateLanguage.fromLanguageTag(tag)) { "Unsupported translation language: $tag" }
}
