#include <jni.h>
#include <PdfEditor/private/pdfeditorOnLoad.hpp>

#include <fbjni/fbjni.h>


JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* vm, void*) {
  return facebook::jni::initialize(vm, []() {
    margelo::nitro::pdfeditor::registerAllNatives();
  });
}