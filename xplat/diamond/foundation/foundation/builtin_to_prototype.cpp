/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#include "builtin_to_prototype.h"

#include <array>
#include <type_traits>
#include <unordered_map>
#include <utility>

namespace diamond::engine {

// Constexpr array for compile-time size checking and O(1) map construction.
// NOTE: When adding a new Builtin enum value, you MUST add a corresponding
// entry here. The static_assert below will cause a COMPILE-TIME error if any
// value is missing.
constexpr auto kBuiltinMappings = std::to_array<
    std::pair<Builtin, const char*>>({
    {Builtin::DO_NOTHING, ""},

    // Math
    {Builtin::ADDITION, "builtin.math.add"},
    {Builtin::SUBTRACTION, "builtin.math.sub"},
    {Builtin::MULTIPLICATION, "builtin.math.mul"},
    {Builtin::DIVISION, "builtin.math.div"},
    {Builtin::MODULO, "builtin.math.mod"},
    {Builtin::MINIMUM, "builtin.math.min"},
    {Builtin::MAXIMUM, "builtin.math.max"},
    {Builtin::ROUND, "builtin.math.round"},
    {Builtin::LENGTH, "builtin.math.length"},
    {Builtin::ARCTANGENT, "builtin.math.atan"},
    {Builtin::SINE, "builtin.math.sin"},
    {Builtin::COSINE, "builtin.math.cos"},
    {Builtin::POWER, "builtin.math.pow"},
    {Builtin::SQUARE_ROOT, "builtin.math.sqrt"},
    {Builtin::ABSOLUTE_VALUE, "builtin.math.abs"},

    // Utility
    {Builtin::TRANSITION, "builtin.transition"},
    {Builtin::PROGRESS, "builtin.progress"},
    {Builtin::CLIP, "builtin.range"},
    {Builtin::REVERSE_PROGRESS, "origami.reverseProgress"},
    {Builtin::COMMENT, "builtin.comment"},
    {Builtin::PHOTO_LIBRARY, "builtin.photoLibrary"},
    {Builtin::AUDIO_METERING, "builtin.audioMetering"},
    {Builtin::GPS, "builtin.gps"},
    {Builtin::MOUSE_CURSOR, "builtin.mouseCursor"},
    {Builtin::PHOTO_ALBUMS, "builtin.photoAlbums"},
    {Builtin::PHOTO_MEDIA_INFO, "builtin.photoMediaInfo"},
    {Builtin::DEBUG_OUTPUT_LOG, "builtin.debugOutputLog"},

    // Logic
    {Builtin::OR, "builtin.logic.or"},
    {Builtin::AND, "builtin.logic.and"},
    {Builtin::NOT, "builtin.logic.not"},

    // Comparison
    {Builtin::COMPARE_EQ, "builtin.compare.eq"},
    {Builtin::COMPARE_GT, "builtin.compare.gt"},
    {Builtin::COMPARE_LT, "builtin.compare.lt"},
    {Builtin::COMPARE_GTEQ, "builtin.compare.gteq"},
    {Builtin::COMPARE_LTEQ, "builtin.compare.lteq"},
    {Builtin::COMPARE_EQ_APPROX, "builtin.compare.equalApprox"},

    // Flow control & animation
    {Builtin::OPTION_PICKER, "builtin.multiplexer"},
    {Builtin::OPTION_SENDER, "builtin.demultiplexer"},
    {Builtin::SPLITTER, "builtin.splitter"},
    {Builtin::DELAY_1, "builtin.delay1"},
    {Builtin::DELAY, "builtin.delay"},
    {Builtin::SWITCH, "builtin.switch"},
    {Builtin::BOUNCY, "builtin.bouncy"},
    {Builtin::PULSE, "builtin.pulse"},
    {Builtin::REPEATING_PULSE, "builtin.repeatingPulse"},
    {Builtin::PULSE_ON_START, "builtin.pulseOnStart"},
    {Builtin::PULSE_ON_CHANGE, "builtin.pulseOnChange"},
    {Builtin::SAMPLE_HOLD, "builtin.sample"},
    {Builtin::COUNTER, "builtin.counter"},
    {Builtin::MOMENTUM_SCROLLING, "builtin.momentumScrolling"},
    {Builtin::BOUNCY_CONVERTER, "builtin.bouncyConverter"},
    {Builtin::OPTION_SWITCH, "builtin.indexSwitch"},
    {Builtin::OPTION_EQUALS, "builtin.optionEquals"},
    {Builtin::OPTION_EQUALS_2, "builtin.optionEquals2"},
    {Builtin::CLASSIC_ANIMATION, "builtin.classicAnimation"},
    {Builtin::SMOOTH_VALUE, "builtin.smoothValue"},
    {Builtin::REPEATING_MOTION, "builtin.repeatingMotion"},
    {Builtin::CURVE, "builtin.curve"},
    {Builtin::RANDOM, "builtin.random"},
    {Builtin::CUBIC_BEZIER, "builtin.cubicBezier"},
    {Builtin::CUBIC_BEZIER_ANIMATION, "builtin.cubicAnimation"},
    {Builtin::SPRING_ANIMATION, "builtin.springAnimation"},
    {Builtin::SPRING_CONVERTER, "builtin.springConverter"},
    {Builtin::FLUID_SPRING_ANIMATION, "builtin.fluidSpringAnimation"},
    {Builtin::FLUID_SPRING_CONVERTER, "builtin.fluidSpringConverter"},

    // Data encoding
    {Builtin::BASE64_ENCODE, "builtin.data.base64.encode"},
    {Builtin::BASE64_DECODE, "builtin.data.base64.decode"},

    // Layer effects
    {Builtin::BLUR_LAYER_EFFECT, "builtin.blurLayerEffect"},
    {Builtin::BRIGHTNESS_LAYER_EFFECT, "builtin.brightnessLayerEffect"},
    {Builtin::CONTRAST_LAYER_EFFECT, "builtin.contrastLayerEffect"},
    {Builtin::SATURATION_LAYER_EFFECT, "builtin.saturationLayerEffect"},
    {Builtin::HUE_ROTATE_LAYER_EFFECT, "builtin.hueRotateLayerEffect"},
    {Builtin::INVERT_LAYER_EFFECT, "builtin.invertLayerEffect"},
    {Builtin::SEPIA_LAYER_EFFECT, "builtin.sepiaLayerEffect"},
    {Builtin::LAYER_EFFECT_COMBINER, "builtin.layerEffectCombiner"},
    {Builtin::EDR_GAIN_LAYER_EFFECT, "builtin.edrGainLayerEffect"},
    {Builtin::METEOR_LAYER_EFFECT, "builtin.meteorLayerEffect"},
    {Builtin::MULTIPLY_COLOR_LAYER_EFFECT, "builtin.multiplyColorLayerEffect"},
    {Builtin::COLOR_ADD_LAYER_EFFECT, "builtin.colorAddLayerEffect"},
    {Builtin::COLOR_SUBTRACT_LAYER_EFFECT, "builtin.colorSubtractLayerEffect"},
    {Builtin::ALPHA_THRESHOLD_LAYER_EFFECT,
     "builtin.alphaThresholdLayerEffect"},
    {Builtin::ALPHA_SMOOTH_THRESHOLD_LAYER_EFFECT,
     "builtin.alphaSmoothThresholdLayerEffect"},
    {Builtin::LUMINANCE_TO_ALPHA_LAYER_EFFECT,
     "builtin.luminanceToAlphaLayerEffect"},
    {Builtin::CHROMATIC_ABERRATION_LAYER_EFFECT,
     "builtin.chromaticAberrationLayerEffect"},
    {Builtin::CHROMATIC_ABERRATION_MAP_LAYER_EFFECT,
     "builtin.chromaticAberrationMapLayerEffect"},
    {Builtin::DISPLACEMENT_MAP_LAYER_EFFECT,
     "builtin.displacementMapLayerEffect"},
    {Builtin::VARIABLE_BLUR_LAYER_EFFECT, "builtin.variableBlurLayerEffect"},
    {Builtin::DISTANCE_FIELD_LAYER_EFFECT, "builtin.distanceFieldLayerEffect"},
    {Builtin::SRL_LAYER_EFFECT, "builtin.srlLayerEffect"},
    {Builtin::COMPRESS_LUMINANCE_LAYER_EFFECT,
     "builtin.compressLuminanceLayerEffect"},
    {Builtin::VIBRANT_LIGHT_LAYER_EFFECT, "builtin.vibrantLightLayerEffect"},
    {Builtin::VIBRANT_DARK_LAYER_EFFECT, "builtin.vibrantDarkLayerEffect"},
    {Builtin::VIBRANT_LUMINANCE_CURVE_IGNORE_ALPHA_LAYER_EFFECT,
     "builtin.vibrantLuminanceCurveIgnoreAlphaLayerEffect"},
    {Builtin::LIMIT_AVERAGE_PIXEL_LUMINANCE_LAYER_EFFECT,
     "builtin.limitAveragePixelLuminanceLayerEffect"},
    {Builtin::SDR_NORMALIZE_LAYER_EFFECT, "builtin.sdrNormalizeLayerEffect"},
    {Builtin::EDR_GAIN_MULTIPLY_LAYER_EFFECT,
     "builtin.edrGainMultiplyLayerEffect"},
    {Builtin::LUMINANCE_MAP_LAYER_EFFECT, "builtin.luminanceMapLayerEffect"},
    {Builtin::LUMINANCE_CURVE_MAP_LAYER_EFFECT,
     "builtin.luminanceCurveMapLayerEffect"},
    {Builtin::LUT_LAYER_EFFECT, "builtin.lutLayerEffect"},
    {Builtin::CURVES_LAYER_EFFECT, "builtin.curvesLayerEffect"},

    // Combiner (both map to the same value)
    {Builtin::COMBINER, "builtin.layer.combiner"},
    {Builtin::COMBINER_BASIC, "builtin.layer.combiner"},

    // Time & device input
    {Builtin::TIME, "builtin.time"},
    {Builtin::DATE_TIME_FORMATTER, "builtin.time.formatter"},
    {Builtin::DEVICE_TIME, "builtin.time.device"},
    {Builtin::MOUSE, "builtin.mouse"},
    {Builtin::DEVICE_INFO, "builtin.deviceInfo"},
    {Builtin::DEVICE_IDENTIFIER, "builtin.deviceIdentifier"},
    {Builtin::DEVICE_BUTTON, "builtin.deviceButton"},
    {Builtin::DEVICE_ORIENTATION, "builtin.deviceOrientation"},
    {Builtin::TRACKPAD, "builtin.trackpad"},
    {Builtin::KEYBOARD, "builtin.keyboard"},
    {Builtin::TOUCHES, "builtin.touches"},
    {Builtin::BROWSER_CHROME, "builtin.browser.chrome"},
    {Builtin::BROWSER_BUTTONS, "builtin.browser.buttons"},
    {Builtin::MOTION, "builtin.motion"},
    {Builtin::WAIT_TIMER, "builtin.waitTimer"},
    {Builtin::GAME_CONTROLLER, "builtin.gameController"},
    {Builtin::STOPWATCH, "builtin.stopwatch"},
    {Builtin::VIRTUAL_TOUCH, "builtin.virtualTouch"},
    {Builtin::SMART_GLASSES_DEVICE, "builtin.smartglasses.device"},
    {Builtin::SMART_GLASSES_LED, "builtin.smartglasses.led"},
    {Builtin::SMART_GLASSES_AUDIO, "builtin.smartglasses.audio"},
    {Builtin::SMART_GLASSES_MEDIA, "builtin.smartglasses.media"},
    {Builtin::SG_EMG_GESTURE, "builtin.smartglasses.emg.gesture"},
    {Builtin::GLASSES_MICROPHONE, "builtin.glasses.microphone"},
    {Builtin::GLASSES_SPEAKER, "builtin.glasses.speaker"},
    {Builtin::GLASSES_MDNS, "builtin.glasses.mdns"},

    // Shapes
    {Builtin::SHAPE_ROUND_RECT, "builtin.shape.roundRect"},
    {Builtin::SHAPE_RECT, "builtin.shape.rect"},
    {Builtin::SHAPE_CIRCLE, "builtin.shape.circle"},
    {Builtin::SHAPE_TRIANGLE, "builtin.shape.triangle"},
    {Builtin::SHAPE_ELLIPSE, "builtin.shape.ellipse"},
    {Builtin::SHAPE_TRANSFORM, "builtin.shape.transform"},
    {Builtin::SHAPE_UNION, "builtin.shape.union"},

    // Layers
    {Builtin::LAYER, "builtin.layer.layer"},
    {Builtin::SHAPE_LAYER, "builtin.layer.shape"},
    {Builtin::TEXT_LAYER, "builtin.layer.text"},
    {Builtin::MODEL_LAYER, "builtin.layer.model"},
    {Builtin::COLOR_FILL_LAYER, "builtin.layer.fill"},
    {Builtin::PARTICLE_LAYER, "builtin.layer.particle"},
    {Builtin::GRADIENT_LAYER, "builtin.layer.gradient"},
    {Builtin::VIDEO_LAYER, "builtin.layer.video"},
    {Builtin::SUBLAYER_CONTAINER, "builtin.layer.sublayerPlaceholder"},
    {Builtin::PRIVATE_BLUR_LAYER, "private.layer.blur"},
    {Builtin::PRIVATE_REFLECTIVE_LAYER, "private.layer.reflective"},
    {Builtin::PRIVATE_REFLECTIVE_CONTAINER,
     "private.layer.reflectiveContainer"},
    {Builtin::PRIVATE_REFLECTIVE_ELEMENT, "private.layer.reflectiveElement"},
    {Builtin::EMBODIMENT_LAYER, "builtin.layer.embodiment"}, // DEPRECATED
    {Builtin::TEXT_INPUT_LAYER, "builtin.layer.textInput"},
    {Builtin::YOGA_LAYER, "builtin.layer.yoga"},
    {Builtin::HLS_LAYER, "builtin.layer.hls"},
    {Builtin::KEYFRAMES1_LAYER, "builtin.layer.keyframes"},
    {Builtin::KEYFRAMES_LAYER, "builtin.layer.keyframes2"},
    {Builtin::ILLUSTRATION_LAYER, "builtin.layer.illustration"}, // DEPRECATED
    {Builtin::RECTANGLE_LAYER, "builtin.layer.rectangle"},
    {Builtin::ELLIPSE_LAYER, "builtin.layer.ellipse"},
    {Builtin::JAVASCRIPT_LAYER, "builtin.layer.javascript"}, // DEPRECATED
    {Builtin::IMAGE_LAYER, "builtin.layer.image"},
    {Builtin::STATIC_MAP_LAYER, "builtin.layer.staticMap"},
    {Builtin::MAP_VIEW_LAYER, "builtin.layer.mapView"},
    {Builtin::LOTTIE_LAYER, "builtin.layer.lottie"},
    {Builtin::LAYER_3D_SCENE_GROUP, "builtin.layer.scene3dgroup"},
    {Builtin::SHADER_LAYER, "builtin.layer.shader"},
    {Builtin::CLONE_LAYER, "builtin.layer.clone"},
    {Builtin::VIEW_3D_LAYER, "builtin.layer.view3d"},
    {Builtin::MODEL_3D_LAYER, "builtin.layer.model3d"},
    {Builtin::GROUP_3D_LAYER, "builtin.layer.group3d"},
    {Builtin::LAYER_END, ""},
    {Builtin::LAYER_3D_END, ""},

    // Layer info & interaction
    {Builtin::LAYER_INFO, "builtin.layer.size"},
    {Builtin::IMAGE_INFO, "builtin.layer.imageInfo"},
    {Builtin::VIDEO_INFO, "builtin.layer.videoInfo"},
    {Builtin::INTERACTION, "builtin.layer.interaction"},
    {Builtin::GESTURE, "builtin.layer.gesture"},
    {Builtin::HOVER, "builtin.layer.hover"},
    {Builtin::SCROLL, "builtin.layer.scroll"},
    {Builtin::SCROLL_SETTINGS, "builtin.layer.scroll.settings"},
    {Builtin::TEXT_INPUT_INFO, "builtin.layer.textInput.info"},
    {Builtin::KEYBOARD_INFO, "builtin.keyboard.info"},
    {Builtin::SPEECH_SYNTHESIS, "builtin.speechSynthesis"},
    {Builtin::CONVERT_POSITION, "builtin.layer.convertPosition"},

    // Spark
    {Builtin::SPARK_EFFECT_INFO, "builtin.layer.sparkEffectInfo"},
    {Builtin::SPARK_PLAYER, "builtin.sparkPlayer"},
    {Builtin::SPARK_FILE_ASSET_REPLACER, "builtin.spark_asset_replacer"},

    // Text
    {Builtin::TEXT_SIZE, "builtin.textSize"},
    {Builtin::TEXT_LENGTH, "builtin.textLength"},
    {Builtin::TEXT_SUBSTRING, "builtin.textSubstring"},
    {Builtin::TEXT_PREFIX, "builtin.textPrefix"},
    {Builtin::TEXT_SUFFIX, "builtin.textSuffix"},
    {Builtin::TEXT_TRANSFORM, "builtin.textTransform"},
    {Builtin::TEXT_STYLE, "builtin.textStyle"},
    {Builtin::TEXT_STYLE_BUILDER, "builtin.textStyleBuilder"},
    {Builtin::TEXT_REPLACE, "builtin.textReplace"},
    {Builtin::TEXT_SPLIT_BY_TOKEN, "builtin.textSplitByToken"},

    // Audio & haptics
    {Builtin::SOUND_PLAYER, "builtin.soundPlayer"},
    {Builtin::HAPTIC_PLAYER, "builtin.hapticPlayer"},
    {Builtin::SNAPSHOT, "builtin.snapshot"},

    // Camera, detection & vectors
    {Builtin::CAMERA, "builtin.camera"},
    {Builtin::MICROPHONE, "builtin.microphone"},
    {Builtin::FACE_DETECTION, "builtin.faceDetection"},
    {Builtin::QR_DETECTION, "builtin.qrDetection"},
    {Builtin::SALIENCY_DETECTION, "builtin.saliencyDetection"},
    {Builtin::OBJECT_DETECTION, "builtin.objectDetection"},
    {Builtin::WORLD_TRACKING, "builtin.worldTracking"},
    {Builtin::HAND_JOINT_DETECTION, "builtin.handJointDetection"},
    {Builtin::MAKE_VEC2, "builtin.point"},
    {Builtin::MAKE_VEC3, "builtin.point3D"},
    {Builtin::MAKE_VEC4, "builtin.vec4"},
    {Builtin::GET_VEC2, "builtin.getPoint"},
    {Builtin::GET_VEC3, "builtin.getPoint3D"},
    {Builtin::GET_VEC4, "builtin.getVec4"},
    {Builtin::RGB_COLOR, "builtin.color.rgb"},
    {Builtin::HSL_COLOR, "builtin.color.hsl"},
    {Builtin::HEX_COLOR, "builtin.color.hex"},
    {Builtin::COLOR_TO_RGB, "builtin.color.toRgb"},
    {Builtin::COLOR_TO_HSL, "builtin.color.toHsl"},
    {Builtin::COLOR_TO_HEX, "builtin.color.toHex"},
    {Builtin::ACCENT_COLOR, "builtin.color.accentColor"},
    {Builtin::MAKE_SPACING_VEC2, "builtin.makeSpacingVec2"},
    {Builtin::GET_SPACING_VEC2, "builtin.getSpacingVec2"},
    {Builtin::GRADIENT_BUILDER, "builtin.gradient.builder"},

    // Data structures
    {Builtin::STRUCTURE_NONE, ""},
    {Builtin::STRUCTURE_FORMATTER, "builtin.structure.format"},
    {Builtin::TEXT_TO_JSON, "builtin.structure.text2json"},
    {Builtin::ARRAY_INDEX, "builtin.structure.array.index"},
    {Builtin::ARRAY_BUILDER, "builtin.structure.array.builder"},
    {Builtin::OBJECT_KEY, "builtin.structure.dictionary.key"},
    {Builtin::ARRAY_COUNT, "builtin.structure.count"},
    {Builtin::ARRAY_APPEND, "builtin.structure.array.append"},
    {Builtin::INDEX_OF, "builtin.structure.array.indexof"},
    {Builtin::CONTAINS,
     "builtin.structure.array.indexof"}, // Deprecated: Uses same prototype as
                                         // INDEX_OF
    {Builtin::ARRAY_REVERSE, "builtin.structure.array.reverse"},
    {Builtin::ARRAY_SORT, "builtin.structure.array.sort"},
    {Builtin::GET_KEYS, "builtin.structure.array.keys"},
    {Builtin::SUBARRAY, "builtin.structure.subarray"},
    {Builtin::PORT_NAME_DICT,
     "deprecated.builtin.structure.dictionary.withPortNames"},
    {Builtin::DATA_FILE, "builtin.dataFile"},
    {Builtin::JSON_OBJECT, "builtin.structure.object"},
    {Builtin::ARRAY_JOIN, "builtin.structure.array.join"},
    {Builtin::SET_OBJECT_FOR_KEY, "builtin.structure.setObjectForKey"},
    {Builtin::STRUCTURE_PATH, "builtin.structure.path"},
    {Builtin::JSON_TO_SHAPE, "builtin.structure.shape"},
    {Builtin::JSON_TO_LOTTIE, "builtin.structure.lottie"},
    {Builtin::OBJECT_JOIN, "builtin.structure.object.join"},

    // Loops
    {Builtin::MAKE_LOOP, "builtin.loop"},
    {Builtin::LOOP_RUNNING_TOTAL,
     "builtin.loop.sum"}, // NOTE: Similar prototype to origami.LoopSum but
                          // not a loop sum.
    {Builtin::ARRAY_TO_LOOP, "builtin.loop.fromArray"},
    {Builtin::LOOP_FILTER, "builtin.loop.select"},
    {Builtin::LOOP_ANY, "builtin.loop.any"},
    {Builtin::LOOP_TO_ARRAY, "builtin.loop.toArray"},
    {Builtin::LOOP_BUILDER, "builtin.loop.builder"},
    {Builtin::LOOP_COUNT, "builtin.loop.count"},
    {Builtin::LOOP_SELECT, "builtin.loop.selectReorder"},
    {Builtin::LOOP_APPEND, "builtin.loop.mutations.append"},
    {Builtin::LOOP_INSERT, "builtin.loop.mutations.insert"},
    {Builtin::LOOP_REMOVE, "builtin.loop.mutations.remove"},
    {Builtin::LOOP_DELETE, "builtin.loop.mutations.delete"},
    {Builtin::LOOP_SHUFFLE, "builtin.loop.mutations.shuffle"},
    {Builtin::LOOP_REVERSE, "builtin.loop.mutations.reverse"},
    {Builtin::LOOP_DEDUPE, "builtin.loop.mutations.dedupe"},
    {Builtin::LOOP_REPLACE, "builtin.loop.mutations.replace"},
    {Builtin::LOOP_JOIN, "builtin.loop.join"},
    {Builtin::LOOP_SUM,
     "origami.LoopSum2"}, // Was converted from component to native.

    // Network & external
    {Builtin::NETWORK_REQUEST, "builtin.network.request"},
    {Builtin::OPEN_URL, "builtin.open.url"},
    {Builtin::RESTART_PROTOTYPE, "builtin.restart.prototype"},
    {Builtin::INTERNAL_FBAPP_INFO, "builtin.network.fbappinfo"},
    {Builtin::JAVASCRIPT, "builtin.javascript"},
    {Builtin::JAVASCRIPT_EXPRESSION, "builtin.javascript.expression"},
    {Builtin::FACEBOOK_LOGIN, "builtin.facebook.login"},
    {Builtin::WEBSOCKET_CONNECT, "builtin.webSocket.connect"},
    {Builtin::WEBSOCKET_SEND, "builtin.webSocket.send"},
    {Builtin::WEBSOCKET_RECEIVE, "builtin.webSocket.receive"},
    {Builtin::BLUETOOTH_MANAGER, "builtin.bluetooth.manager"},
    {Builtin::BLUETOOTH_DEVICE, "builtin.bluetooth.device"},
    {Builtin::BLUETOOTH_SEND, "builtin.bluetooth.send"},
    {Builtin::BLUETOOTH_RECEIVE, "builtin.bluetooth.receive"},

    // Deprecated
    {Builtin::VARIABLE_BROADCASTER,
     "builtin.variableBroadcaster"}, // deprecated
    {Builtin::VARIABLE_RECEIVER, "builtin.variableReceiver"}, // deprecated

    {Builtin::INVALID_VARIANTS, "builtin.invalidVariants"}, // deprecated
    {Builtin::IGNORED_VARIANTS, "builtin.ignoredVariants"}, // deprecated
});

// Compile-time check: number of entries must match the enum value count.
// If this fails, a new Builtin was added to the enum without a corresponding
// entry in kBuiltinMappings above.
static_assert(
    kBuiltinMappings.size() ==
        std::extent_v<std::remove_reference_t<decltype(EnumValuesBuiltin())>>,
    "builtinToPrototype map is missing entries — did you add a new Builtin?");

static const std::unordered_map<Builtin, std::string>&
getBuiltinToPrototypeMap() {
  static const std::unordered_map<Builtin, std::string> builtinMap(
      std::begin(kBuiltinMappings), std::end(kBuiltinMappings));
  return builtinMap;
}

std::string builtinToPrototype(diamond::engine::Builtin builtin) {
  const auto& builtinMap = getBuiltinToPrototypeMap();
  auto it = builtinMap.find(builtin);
  if (it != builtinMap.end()) {
    return it->second;
  }
  return "";
}
} // namespace diamond::engine
