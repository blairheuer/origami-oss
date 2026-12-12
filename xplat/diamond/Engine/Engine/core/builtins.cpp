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

#include "builtins.h"

#include <PreferencesEngine/Preferences.h>

#include "../builtins/AudioMeteringPatch.h"
#include "../builtins/Base64DecodePatch.h"
#include "../builtins/Base64EncodePatch.h"
#include "../builtins/BouncyConverterPatch.h"
#include "../builtins/BouncyPatch.h"
#include "../builtins/ClassicAnimationPatch.h"
#include "../builtins/ClipPatch.h"
#include "../builtins/CommentPatch.h"
#include "../builtins/CompareEqualsApproxPatch.h"
#include "../builtins/ConvertPositionPatch.h"
#include "../builtins/CounterPatch.h"
#include "../builtins/CurvePatch.h"
#include "../builtins/DataFilePatch.h"
#include "../builtins/DateTimeFormatterPatch.h"
#include "../builtins/DebugOutputLogPatch.h"
#include "../builtins/DelayOnePatch.h"
#include "../builtins/DelayPatch.h"
#include "../builtins/DeviceButtonPatch.h"
#include "../builtins/DeviceIdentifierPatch.h"
#include "../builtins/DeviceInfoPatch.h"
#include "../builtins/DeviceOrientationPatch.h"
#include "../builtins/FaceDetectionPatch.h"
#include "../builtins/FluidSpringAnimationPatch.h"
#include "../builtins/FluidSpringConverterPatch.h"
#include "../builtins/GameControllerPatch.h"
#include "../builtins/GesturePatch.h"
#include "../builtins/GradientBuilderPatch.h"
#include "../builtins/HandJointDetectionPatch.h"
#include "../builtins/HapticPlayerPatch.h"
#include "../builtins/HoverPatch.h"
#include "../builtins/ImageInfoPatch.h"
#include "../builtins/ImageLayerPatch.h"
#include "../builtins/InteractionPatch.h"
#include "../builtins/JSON2LottiePatch.h"
#include "../builtins/JavascriptPatch.h"
#include "../builtins/KeyboardPatch.h"
#include "../builtins/Keyframes1Patch.h"
#include "../builtins/KeyframesPatch.h"
#include "../builtins/LocationPatch.h"
#include "../builtins/LoopBuilderPatch.h"
#include "../builtins/LoopJoinPatch.h"
#include "../builtins/LottiePatch.h"
#include "../builtins/MapViewLayerPatch.h"
#include "../builtins/MomentumScrollingPatch.h"
#include "../builtins/MotionPatch.h"
#include "../builtins/MouseCursorPatch.h"
#include "../builtins/MousePatch.h"
#include "../builtins/NetworkRequestPatch.h"
#include "../builtins/OpenURLPatch.h"
#include "../builtins/OptionEqualsPatch.h"
#include "../builtins/OptionEqualsPatch2.h"
#include "../builtins/OptionPickerPatch.h"
#include "../builtins/OptionSenderPatch.h"
#include "../builtins/OptionSwitchPatch.h"
#include "../builtins/PulseOnChangePatch.h"
#include "../builtins/QRDetectionPatch.h"
#include "../builtins/RandomPatch.h"
#include "../builtins/RepeatingMotionPatch.h"
#include "../builtins/RepeatingPulsePatch.h"
#include "../builtins/RestartPrototypePatch.h"
#include "../builtins/RoundPatch.h"
#include "../builtins/SaliencyDetectionPatch.h"
#include "../builtins/SampleHoldPatch.h"
#include "../builtins/ScrollPatch.h"
#include "../builtins/SmoothPatch.h"
#include "../builtins/SnapshotPatch.h"
#include "../builtins/SoundPlayerPatch.h"
#include "../builtins/SpeechSynthesisPatch.h"
#include "../builtins/SpringAnimationOptimizedPatch.h"
#include "../builtins/SpringAnimationPatch.h"
#include "../builtins/SpringConverterPatch.h"
#include "../builtins/StaticMapPatch.h"
#include "../builtins/StopwatchPatch.h"
#include "../builtins/StructurePathPatch.h"
#include "../builtins/SwitchPatch.h"
#include "../builtins/TextLengthPatch.h"
#include "../builtins/TextPrefixPatch.h"
#include "../builtins/TextReplacePatch.h"
#include "../builtins/TextSizePatch.h"
#include "../builtins/TextSplitByTokensPatch.h"
#include "../builtins/TextSubstringPatch.h"
#include "../builtins/TextSuffixPatch.h"
#include "../builtins/TextTransformPatch.h"
#include "../builtins/TouchesPatch.h"
#include "../builtins/TrackpadPatch.h"
#include "../builtins/TransitionPatch.h"
#include "../builtins/VirtualTouchPatch.h"
#include "../builtins/WaitPatch.h"
#include "../builtins/bezier_curve.h"
#include "../builtins/bluetooth_patches.h"
#include "../builtins/browser_chrome.h"
#include "../builtins/color_patches.h"
#include "../builtins/combiner_patch.h"
#include "../builtins/getvec.h"
#include "../builtins/group_input_output_patches.h"
#include "../builtins/layer_effect_patches.h"
#include "../builtins/layers.h"
#include "../builtins/loop_mutation_patches.h"
#include "../builtins/makevec.h"
#include "../builtins/math_operators.h"
#include "../builtins/math_patch.h"
#include "../builtins/media_capture_patches.h"
#include "../builtins/photo_library_patches.h"
#include "../builtins/progress_patch.h"
#include "../builtins/pulse_patch.h"
#include "../builtins/shader_layer.h"
#include "../builtins/shape_patches.h"
#include "../builtins/special_layer_patches.h"
#include "../builtins/splitter.h"
#include "../builtins/spread_patches.h"
#include "../builtins/structure_formatter.h"
#include "../builtins/structure_patches.h"
#include "../builtins/text_layer_patches.h"
#include "../builtins/text_style_patches.h"
#include "../builtins/time_patch.h"
#include "../builtins/trig_patches.h"
#include "../builtins/video_patches.h"
#include "../builtins/view_3d_layer.h"
#include "../builtins/web_socket_patches.h"
#include "../builtins/wireless_patches.h"

namespace diamond::engine {

#if DEBUG
void resetSharedBuiltinRegistryForTesting(void);
#endif

// Helper function for test access to the static registry
static std::shared_ptr<const BuiltinRegistry>& getStaticBuiltinRegistry() {
  static std::shared_ptr<const BuiltinRegistry> sharedBuiltinRegistry = nullptr;
  return sharedBuiltinRegistry;
}

std::shared_ptr<const BuiltinRegistry> getSharedBuiltinRegistry(void) {
  auto& sharedBuiltinRegistry = getStaticBuiltinRegistry();

  // Return cached version if one already exists.
  if (sharedBuiltinRegistry != nullptr) {
    return sharedBuiltinRegistry;
  }

  // Must be first time calling, so we will build the registry, then store
  // in our static shared_ptr and return that.
  auto builtinRegistry = std::make_shared<BuiltinRegistry>();

  auto prototypes = [&](PatchPrototype* impl) {
    builtinRegistry->registerBuiltinPrototypes(impl->patches());
  };

  auto b = [&](PatchPrototype* impl) {
    builtinRegistry->registerBuiltin(std::unique_ptr<PatchPrototype>(impl));
  };

  // As far as I can tell here, we can't use std::bind because the {"A", "B",
  // "C"} list needs to go through function paramater type deduction, not
  // template parameter type deduction to become an
  // std::initializer_list<std::string>

  auto withMath = [](std::initializer_list<std::string>&& aliases) {
    std::vector<std::string> v(aliases);
    v.push_back(kEditorDataLibraryInfoAliasMath);
    return v;
  };

  auto withLogic = [](std::initializer_list<std::string>&& aliases) {
    std::vector<std::string> v(aliases);
    v.push_back(kEditorDataLibraryInfoAliasLogic);
    return v;
  };

  auto withCond = [](std::initializer_list<std::string>&& aliases) {
    std::vector<std::string> v(aliases);
    v.push_back(kEditorDataLibraryInfoAliasConditional);
    return v;
  };

  b(new MathPatch<plus_op>(
      Builtin::ADDITION,
      "+",
      withMath({"Add", "Plus", "+"}),
      {AdditionShortcut}));
  b(new MathPatch<minus_op>(
      Builtin::SUBTRACTION,
      "-",
      withMath({"Subtract", "Minus", "-"}),
      {SubstractionShortcut}));
  b(new MathPatch<mult_op>(
      Builtin::MULTIPLICATION,
      "\u00D7",
      withMath({"Multiply", "Times", "*", "x"}),
      {MultiplyShortcut}));
  b(new MathPatch<div_op>(
      Builtin::DIVISION,
      "\u2215",
      withMath({"Divide", "Over", "\u00F7", "/"}),
      {DivideShortcut}));
  b(new MathPatch<mod_op>(
      Builtin::MODULO,
      "Mod",
      withMath({"Modulo", "Remainder", "%"}),
      {ModuloShortcut},
      {kEditorDataLibraryInfoTagUnimportant}));
  b(new MathPatch<min_op>(Builtin::MINIMUM, "Min", withMath({"Minimum"})));
  b(new MathPatch<max_op>(Builtin::MAXIMUM, "Max", withMath({"Maximum"})));
  b(new ArctangentPatch);
  b(new SinePatch);
  b(new CosinePatch);
  b(new MathPatchUnary<length_op>(Builtin::LENGTH, "Length", {"Distance"}));
  b(new TransitionPatch);
  b(new ProgressPatch);
  b(new ReverseProgressPatch);
  b(new ClipPatch);
  b(new RoundPatch);
  b(new MathPatch<pow_op>(
      Builtin::POWER,
      "Power",
      withMath({"Exponent", "Squared", "Cubed", "^"}),
      {PowerShortcut}));
  b(new MathPatchUnary<sqrt_op>(
      Builtin::SQUARE_ROOT,
      "\u221A",
      withMath({"Square Root", "Root", "sqrt"})));
  b(new MathPatchUnary<abs_op>(
      Builtin::ABSOLUTE_VALUE, "Absolute Value", {"abs", "|"}));
  b(new CommentPatch);

  // TODO: need to come up with a solution that works for equals operators,
  // since the accumulator of type Bool doesn't work for them.
  b(new ComparePatch<eq_op>(
      Builtin::COMPARE_EQ,
      "Equals Exactly",
      withCond({"="}),
      {EqualsExactlyShortcut},
      {kEditorDataLibraryInfoTagUnimportant}));
  b(new ComparePatch<gt_op>(
      Builtin::COMPARE_GT,
      "Greater Than",
      withCond({">", "Bigger Than", "More Than"}),
      {GreaterThanShortcut}));
  b(new ComparePatch<lt_op>(
      Builtin::COMPARE_LT,
      "Less Than",
      withCond({"<", "Smaller Than", "Fewer Than"}),
      {LessThanShortcut}));
  b(new ComparePatch<gteq_op>(
      Builtin::COMPARE_GTEQ,
      "Greater or Equal",
      withCond(
          {">=",
           "Greater Than or Equal To",
           "Bigger Than or Equal To",
           "More Than or Equal To"})));
  b(new ComparePatch<lteq_op>(
      Builtin::COMPARE_LTEQ,
      "Less or Equal",
      withCond(
          {"<=",
           "Less Than or Equal To",
           "Smaller Than or Equal To",
           "Fewer Than or Equal To"})));
  b(new CompareEqualsApproxPatch);

  b(new MathPatch<or_op>(
      Builtin::OR,
      "Or",
      withLogic({}),
      {ORShortcut},
      {kEditorDataLibraryInfoTagImportant},
      kEditorDataLibraryInfoCategoryLogic));
  b(new MathPatch<and_op>(
      Builtin::AND,
      "And",
      withLogic({}),
      {ANDShortcut},
      {kEditorDataLibraryInfoTagImportant},
      kEditorDataLibraryInfoCategoryLogic));
  b(new MathPatchUnary<not_op>(
      Builtin::NOT,
      "Not",
      withLogic({"!"}),
      {NOTShortcut},
      {kEditorDataLibraryInfoTagImportant},
      kEditorDataLibraryInfoCategoryLogic));

  b(new OptionPickerPatch());
  b(new OptionSenderPatch());
  b(new OptionSwitchPatch());
  b(new OptionEqualsPatch());
  b(new OptionEqualsPatch2());

  b(new MousePatch());
  b(new TimePatch());
  b(new DeviceTimePatch());
  b(new DateTimeFormatterPatch());
  b(new DeviceInfoPatch);
  b(new DeviceIdentifierPatch());
  b(new DeviceButtonPatch);
  b(new DeviceOrientationPatch);
  b(new StopwatchPatch());

  b(new SwitchPatch());
  b(new BouncyPatch());
  b(new BouncyConverterPatch());
  b(new SmoothPatch());
  b(new ClassicAnimationPatch());
  b(new RepeatingMotionPatch());
  b(new CurvePatch());
  // When this experiment is on use the optimized version of the Spring
  // Animation Patch.
  if (preferences::useOptimizedSpringPatch()) {
    b(new SpringAnimationOptimizedPatch());
  } else {
    b(new SpringAnimationPatch());
  }
  b(new SpringConverterPatch());
  b(new FluidSpringAnimationPatch());
  b(new FluidSpringConverterPatch());
  b(new BlurLayerEffectPatch());
  b(new BrightnessLayerEffectPatch());
  b(new ContrastLayerEffectPatch());
  b(new SaturationLayerEffectPatch());
  b(new HueRotateLayerEffectPatch());
  b(new InvertLayerEffectPatch());
  b(new SepiaLayerEffectPatch());
  b(new LayerEffectCombinerPatch());

  b(new DelayOnePatch());
  b(new DelayPatch());
  b(new PulsePatch);
  b(new RepeatingPulsePatch);
  b(new PulseOnStartPatch);
  b(new PulseOnChangePatch);

  b(new WaitPatch);

  b(new MomentumScrollingPatch);

  b(new SampleHoldPatch);
  b(new CounterPatch);
  b(new RandomPatch);

  b(new CombinerPatch);
  b(new CombinerBasicPatch);

  b(new ShapeRoundRect);
  b(new ShapeCircle);
  b(new ShapeTriangle);
  b(new ShapeUnion);
  b(new ShapeEllipse);

  b(new SplitterPatch);
  // Register all of these prototypes with the SPLITTER builtin
  prototypes(std::make_unique<WirelessBroadcasterPatch>().get());
  prototypes(std::make_unique<WirelessReceiverPatch>().get());
  prototypes(std::make_unique<GroupInputPatch>().get());
  prototypes(std::make_unique<GroupOutputPatch>().get());

  b(new MakeVec2Patch);
  b(new MakeVec3Patch);
  b(new MakeVec4Patch);
  b(new GetVec2Patch);
  b(new GetVec3Patch);
  b(new GetVec4Patch);
  b(new ColorFromRGB);
  b(new ColorFromHSL);
  b(new ColorFromHex);
  b(new ColorToRGB);
  b(new ColorToHSL);
  b(new ColorToHex);

  b(new LayerPatch);
  b(new ImageLayerPatch);
  b(new SublayerContainerLayerPatch);
  b(new VideoLayerPatch);
  b(new ShapeLayerPatch);
  b(new RectangleLayerPatch);
  b(new EllipseLayerPatch);
  b(new TextLayerPatch);
  b(new FillLayerPatch);
  b(new ParticleLayerPatch);
  b(new GradientLayerPatch);
  b(new LayerInfoPatch);
  b(new ConvertPositionPatch);
  b(new ImageInfoPatch);
  b(new BlurLayerPatch);
  b(new TextInputLayerPatch);
  b(new InteractionPatch);
  b(new GesturePatch);
  b(new HoverPatch);
  b(new VideoInfoPatch);
  b(new TextInputInfoPatch);
  b(new KeyboardInfoPatch);
  b(new HLSLayerPatch);
  b(new Keyframes1Patch);
  b(new StaticMapPatch);
  b(new LottiePatch);
  b(new JSON2LottiePatch);
  b(new LayerPerspectiveGroupPatch);

  b(new DebugOutputLogPatch);

  b(new SoundPlayerPatch);
  b(new SpeechSynthesisPatch);
  b(new HapticPlayerPatch);

  b(new CameraPatch);
  b(new MicrophonePatch);

  b(new AudioMeteringPatch);

  b(new TextSizePatch);
  b(new TextLengthPatch);
  b(new TextSubstringPatch);
  b(new TextPrefixPatch);
  b(new TextSuffixPatch);
  b(new TextTransformPatch);
  b(new TextReplacePatch);
  b(new TextSplitByTokensPatch);

  b(new TrackpadPatch);
  b(new TouchesPatch);
  b(new KeyboardPatch);
  b(new BrowserChromePatch);
  b(new BrowserButtonsPatch);
  b(new MotionPatch);
  b(new GameControllerPatch);
  b(new PhotoLibraryPatch);
  b(new PhotoAlbumsPatch);
  b(new PhotoMediaInfoPatch);
  b(new LocationPatch);
  b(new MouseCursorPatch);
  b(new VirtualTouchPatch);

  b(new UnstructuredToTextPatch);
  b(new UnstructuredToShapePatch);
  b(new TextToUnstructuredPatch);
  b(new ArrayIndexPatch);
  b(new ArrayAppendPatch);
  b(new ArrayReversePatch);
  b(new ArraySortPatch);
  b(new GetKeysPatch);
  b(new ObjectForKeyPatch);
  b(new ArrayCountPatch);
  b(new PortNameDictionaryPatch);
  b(new ArrayBuilderPatch);
  b(new SubarrayPatch);
  b(new JSONObjectPatch);
  b(new SetObjectForKeyPatch);
  b(new StructurePathPatch);
  b(new IndexOfPatch);
  b(new IndexOfPatch(
      Builtin::CONTAINS)); // Deprecated: Uses same implementation of INDEX_OF
  b(new ArrayJoin);
  b(new ObjectJoin);

  b(new LoopPatch);
  b(new LoopRunningTotalPatch);
  b(new ArrayToLoopPatch);
  b(new DataFilePatch);
  b(new LoopFilterPatch);
  b(new LoopAnyPatch);
  b(new LoopToArrayPatch);
  b(new LoopBuilderPatch);
  b(new LoopCountPatch);
  b(new LoopSelectPatch);
  b(new LoopMutationPatch<LoopMutations::Append>(
      Builtin::LOOP_APPEND, "Insert at End"));
  b(new LoopMutationPatch<LoopMutations::Insert>(
      Builtin::LOOP_INSERT, "Insert"));
  b(new LoopMutationPatch<LoopMutations::Remove>(
      Builtin::LOOP_REMOVE, "Remove Last"));
  b(new LoopMutationPatch<LoopMutations::Delete>(
      Builtin::LOOP_DELETE, "Remove"));
  b(new LoopMutationPatch<LoopMutations::Shuffle>(
      Builtin::LOOP_SHUFFLE, "Shuffle"));
  b(new LoopMutationPatch<LoopMutations::Dedupe>(
      Builtin::LOOP_DEDUPE, "Dedupe"));
  b(new LoopMutationPatch<LoopMutations::Replace>(
      Builtin::LOOP_REPLACE, "Replace"));
  b(new LoopReversePatch);
  b(new LoopJoinPatch);
  b(new LoopSumPatch);
  b(new JavascriptPatch(JavascriptPatch::PatchType::Expression));
  b(new RestartPrototypePatch);
  b(new NetworkRequestPatch);
  b(new Base64EncodePatch);
  b(new Base64DecodePatch);
  b(new OpenURLPatch);

  b(new ScrollPatch);
  b(new ScrollSettingsPatch);

  b(new TextStylePatch);
  b(new TextStyleBuilderPatch);

  b(new BezierCurvePatch());
  b(new BezierCurveAnimationPatch());

  b(new MakeSpacingPatch);
  b(new GetSpacingPatch);

  b(new GradientBuilderPatch);

  b(new FaceDetectionPatch);
  b(new HandJointDetectionPatch);
  b(new SnapshotPatch);
  b(new QRDetectionPatch);
  b(new SaliencyDetectionPatch);
  b(new JavascriptPatch(JavascriptPatch::PatchType::Normal));
  b(new WebSocketConnectPatch);
  b(new WebSocketSendPatch);
  b(new WebSocketReceivePatch);
  b(new BTManagerPatch);
  b(new BTDevicePatch);
  b(new BTSendPatch);
  b(new BTReceivePatch);
  b(new ShaderLayerPatch);
  b(new CloneLayerPatch);
  b(new View3DLayerPatch);
  b(new Model3DLayerPatch);
  b(new Group3DLayerPatch);
  b(new ReflectiveLayerPatch);
  b(new ReflectiveContainerLayerPatch);
  b(new ReflectiveElementLayerPatch);
  b(new EDRGainLayerEffectPatch());
  b(new MeteorLayerEffectPatch());
  b(new MultiplyColorLayerEffectPatch());
  b(new ColorAddLayerEffectPatch());
  b(new ColorSubtractLayerEffectPatch());
  b(new AlphaThresholdLayerEffectPatch());
  b(new AlphaSmoothThresholdLayerEffectPatch());
  b(new LuminanceToAlphaLayerEffectPatch());
  b(new ChromaticAberrationLayerEffectPatch());
  b(new ChromaticAberrationMapLayerEffectPatch());
  b(new DisplacementMapLayerEffectPatch());
  b(new VariableBlurLayerEffectPatch());
  b(new DistanceFieldLayerEffectPatch());
  b(new SRLLayerEffectPatch());
  b(new CompressLuminanceLayerEffectPatch());
  b(new VibrantLightLayerEffectPatch());
  b(new VibrantDarkLayerEffectPatch());
  b(new LimitAveragePixelLuminanceLayerEffectPatch());
  b(new SDRNormalizeLayerEffectPatch());
  b(new EDRGainMultiplyLayerEffectPatch());
  b(new LuminanceMapLayerEffectPatch());
  b(new LuminanceCurveMapLayerEffectPatch());
  b(new CurvesLayerEffectPatch());
  b(new MapViewLayerPatch);

#pragma mark - Internal Patches

#if   TARGET_OS_IPHONE
  b(new KeyframesPatch);
#endif

  sharedBuiltinRegistry = std::move(builtinRegistry);
  return sharedBuiltinRegistry;
}

#if DEBUG
// Test-only function to reset the shared builtin registry
void resetSharedBuiltinRegistryForTesting(void) {
  getStaticBuiltinRegistry() = nullptr;
}
#endif

} // namespace diamond::engine
