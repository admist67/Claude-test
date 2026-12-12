# kotlinx.serialization ships its own consumer rules; keep our @Serializable models' companions.
-keepclassmembers @kotlinx.serialization.Serializable class app.iskra.** {
    *** Companion;
    kotlinx.serialization.KSerializer serializer(...);
}
-keep,includedescriptorclasses class app.iskra.**$$serializer { *; }
