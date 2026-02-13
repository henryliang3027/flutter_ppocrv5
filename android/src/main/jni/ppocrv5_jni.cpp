#include <android/asset_manager_jni.h>
#include <android/log.h>

#include <jni.h>

#include <string>
#include <vector>

#include <platform.h>

#include "ppocrv5.h"
#include "ppocrv5_dict.h"

#include <opencv2/core/core.hpp>
#include <opencv2/imgproc/imgproc.hpp>
#include <opencv2/highgui/highgui.hpp>

#if __ARM_NEON
#include <arm_neon.h>
#endif // __ARM_NEON

#define TAG "flutter_ppocrv5"
#define LOGD(...) __android_log_print(ANDROID_LOG_DEBUG, TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, TAG, __VA_ARGS__)

static PPOCRv5* g_ppocrv5 = 0;
static ncnn::Mutex lock;

// Helper: convert Object list to Java ArrayList<HashMap<String, Object>>
static jobject objects_to_java(JNIEnv* env, const cv::Mat& rgb, const std::vector<Object>& objects)
{
    // Get ArrayList class and constructor
    jclass arrayListClass = env->FindClass("java/util/ArrayList");
    jmethodID arrayListInit = env->GetMethodID(arrayListClass, "<init>", "()V");
    jmethodID arrayListAdd = env->GetMethodID(arrayListClass, "add", "(Ljava/lang/Object;)Z");

    // Get HashMap class and constructor
    jclass hashMapClass = env->FindClass("java/util/HashMap");
    jmethodID hashMapInit = env->GetMethodID(hashMapClass, "<init>", "()V");
    jmethodID hashMapPut = env->GetMethodID(hashMapClass, "put", "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;");

    // Boxing classes
    jclass doubleClass = env->FindClass("java/lang/Double");
    jmethodID doubleValueOf = env->GetStaticMethodID(doubleClass, "valueOf", "(D)Ljava/lang/Double;");

    jclass intClass = env->FindClass("java/lang/Integer");
    jmethodID intValueOf = env->GetStaticMethodID(intClass, "valueOf", "(I)Ljava/lang/Integer;");

    jobject resultList = env->NewObject(arrayListClass, arrayListInit);

    for (size_t i = 0; i < objects.size(); i++)
    {
        const Object& obj = objects[i];

        // Build recognized text string
        std::string text;
        float total_prob = 0.f;
        int char_count = 0;
        for (size_t j = 0; j < obj.text.size(); j++)
        {
            const Character& ch = obj.text[j];
            if (ch.id >= character_dict_size)
            {
                if (!text.empty() && text.back() != ' ')
                    text += " ";
                continue;
            }
            text += character_dict[ch.id];
            total_prob += ch.prob;
            char_count++;
        }
        float avg_confidence = char_count > 0 ? total_prob / char_count : 0.f;

        jobject map = env->NewObject(hashMapClass, hashMapInit);

        // "text"
        jstring jtext = env->NewStringUTF(text.c_str());
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("text"), jtext);

        // "confidence"
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("confidence"),
            env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)avg_confidence));

        // Bounding box info from RotatedRect
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("x"),
            env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)obj.rrect.center.x));
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("y"),
            env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)obj.rrect.center.y));
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("width"),
            env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)obj.rrect.size.width));
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("height"),
            env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)obj.rrect.size.height));
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("angle"),
            env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)obj.rrect.angle));

        // "orientation" (0=horizontal, 1=vertical)
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("orientation"),
            env->CallStaticObjectMethod(intClass, intValueOf, (jint)obj.orientation));

        // 4 corner points as List<Double> [x0,y0, x1,y1, x2,y2, x3,y3]
        cv::Point2f corners[4];
        obj.rrect.points(corners);
        jobject cornerList = env->NewObject(arrayListClass, arrayListInit);
        for (int c = 0; c < 4; c++)
        {
            env->CallBooleanMethod(cornerList, arrayListAdd,
                env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)corners[c].x));
            env->CallBooleanMethod(cornerList, arrayListAdd,
                env->CallStaticObjectMethod(doubleClass, doubleValueOf, (jdouble)corners[c].y));
        }
        env->CallObjectMethod(map, hashMapPut, env->NewStringUTF("corners"), cornerList);

        env->CallBooleanMethod(resultList, arrayListAdd, map);
    }

    return resultList;
}

extern "C" {

JNIEXPORT jint JNI_OnLoad(JavaVM* vm, void* reserved)
{
    LOGD("JNI_OnLoad");
    ncnn::create_gpu_instance();
    return JNI_VERSION_1_4;
}

JNIEXPORT void JNI_OnUnload(JavaVM* vm, void* reserved)
{
    LOGD("JNI_OnUnload");
    {
        ncnn::MutexLockGuard g(lock);
        delete g_ppocrv5;
        g_ppocrv5 = 0;
    }
    ncnn::destroy_gpu_instance();
}

// boolean nativeLoadModel(AssetManager mgr, int cpugpu)
JNIEXPORT jboolean JNICALL Java_com_example_flutter_1ppocrv5_FlutterPpocrv5Plugin_nativeLoadModel(
    JNIEnv* env, jobject thiz, jobject assetManager, jint cpugpu)
{
    if (cpugpu < 0 || cpugpu > 2)
        return JNI_FALSE;

    AAssetManager* mgr = AAssetManager_fromJava(env, assetManager);
    LOGD("loadModel %p cpugpu=%d", mgr, cpugpu);

    bool use_fp16 = true;
    bool use_gpu = (int)cpugpu == 1;
    bool use_turnip = (int)cpugpu == 2;

    {
        ncnn::MutexLockGuard g(lock);

        delete g_ppocrv5;
        g_ppocrv5 = 0;

        ncnn::destroy_gpu_instance();

        if (use_turnip)
            ncnn::create_gpu_instance("libvulkan_freedreno.so");
        else if (use_gpu)
            ncnn::create_gpu_instance();

        g_ppocrv5 = new PPOCRv5;
        g_ppocrv5->load(mgr,
            "PP_OCRv5_mobile_det.ncnn.param",
            "PP_OCRv5_mobile_det.ncnn.bin",
            "PP_OCRv5_mobile_rec.ncnn.param",
            "PP_OCRv5_mobile_rec.ncnn.bin",
            use_fp16, use_gpu || use_turnip);
    }

    return JNI_TRUE;
}

// List<Map<String, Object>> nativeDetect(byte[] imageData, int width, int height, int rotation)
JNIEXPORT jobject JNICALL Java_com_example_flutter_1ppocrv5_FlutterPpocrv5Plugin_nativeDetect(
    JNIEnv* env, jobject thiz, jbyteArray imageData, jint width, jint height, jint rotation)
{
    ncnn::MutexLockGuard g(lock);

    if (!g_ppocrv5)
    {
        LOGE("nativeDetect: model not loaded");
        jclass arrayListClass = env->FindClass("java/util/ArrayList");
        jmethodID arrayListInit = env->GetMethodID(arrayListClass, "<init>", "()V");
        return env->NewObject(arrayListClass, arrayListInit);
    }

    jbyte* data = env->GetByteArrayElements(imageData, NULL);
    jint dataLen = env->GetArrayLength(imageData);

    // Convert NV21 to RGB cv::Mat
    cv::Mat nv21(height + height / 2, width, CV_8UC1, (unsigned char*)data);
    cv::Mat rgb;
    cv::cvtColor(nv21, rgb, cv::COLOR_YUV2RGB_NV21);

    env->ReleaseByteArrayElements(imageData, data, JNI_ABORT);

    // Apply rotation if needed
    if (rotation == 90)
    {
        cv::rotate(rgb, rgb, cv::ROTATE_90_CLOCKWISE);
    }
    else if (rotation == 180)
    {
        cv::rotate(rgb, rgb, cv::ROTATE_180);
    }
    else if (rotation == 270)
    {
        cv::rotate(rgb, rgb, cv::ROTATE_90_COUNTERCLOCKWISE);
    }

    std::vector<Object> objects;
    g_ppocrv5->detect_and_recognize(rgb, objects);

    return objects_to_java(env, rgb, objects);
}

// List<Map<String, Object>> nativeDetectFromFile(String filePath)
JNIEXPORT jobject JNICALL Java_com_example_flutter_1ppocrv5_FlutterPpocrv5Plugin_nativeDetectFromFile(
    JNIEnv* env, jobject thiz, jstring filePath)
{
    ncnn::MutexLockGuard g(lock);

    if (!g_ppocrv5)
    {
        LOGE("nativeDetectFromFile: model not loaded");
        jclass arrayListClass = env->FindClass("java/util/ArrayList");
        jmethodID arrayListInit = env->GetMethodID(arrayListClass, "<init>", "()V");
        return env->NewObject(arrayListClass, arrayListInit);
    }

    const char* path = env->GetStringUTFChars(filePath, NULL);
    cv::Mat bgr = cv::imread(path, cv::IMREAD_COLOR);
    env->ReleaseStringUTFChars(filePath, path);

    if (bgr.empty())
    {
        LOGE("nativeDetectFromFile: failed to read image");
        jclass arrayListClass = env->FindClass("java/util/ArrayList");
        jmethodID arrayListInit = env->GetMethodID(arrayListClass, "<init>", "()V");
        return env->NewObject(arrayListClass, arrayListInit);
    }

    cv::Mat rgb;
    cv::cvtColor(bgr, rgb, cv::COLOR_BGR2RGB);

    std::vector<Object> objects;
    g_ppocrv5->detect_and_recognize(rgb, objects);

    return objects_to_java(env, rgb, objects);
}

// void nativeSetTargetSize(int size)
JNIEXPORT void JNICALL Java_com_example_flutter_1ppocrv5_FlutterPpocrv5Plugin_nativeSetTargetSize(
    JNIEnv* env, jobject thiz, jint size)
{
    ncnn::MutexLockGuard g(lock);
    if (g_ppocrv5)
    {
        g_ppocrv5->set_target_size((int)size);
        LOGD("setTargetSize %d", (int)size);
    }
}

} // extern "C"
