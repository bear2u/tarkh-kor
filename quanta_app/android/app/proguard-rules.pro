# ML Kit's MlKitInitProvider builds its component registrars by reflection,
# so R8 must keep their no-arg constructors or translation fails at runtime.
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
-keep class com.google.mlkit.**.*Registrar { <init>(); }
