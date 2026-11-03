# google_mlkit_text_recognition references optional script recognizer classes
# (Chinese/Devanagari/Japanese/Korean) that aren't bundled unless the matching
# language model dependency is added. Safe to ignore since app only uses Latin.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
