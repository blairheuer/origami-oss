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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const DEPatchPrototypeBuiltinPrefix = @"builtin.";
static NSString *const DEPatchPrototypeBuiltinCompPrefix = @"origami.";
static NSString *const DEPatchPrototypeFDSPrefix = @"FDS.";
static NSString *const DEPatchPrototypeiOSPrefix = @"ios.";
static NSString *const DEPatchPrototypeMaterialPrefix = @"material.";

// Normal Patches
static NSString *const DEPatchPrototypeHSLColor = @"builtin.color.hsl";
static NSString *const DEPatchPrototypeSplitter = @"builtin.splitter";
static NSString *const DEPatchPrototypeSwitch = @"builtin.switch";
static NSString *const DEPatchPrototypeTransition = @"builtin.transition";
// This is actually Pop Animation
static NSString *const DEPatchPrototypeSpringAnimation = @"builtin.bouncy";
// This is the new Spring Animation patch
static NSString *const DEPatchPrototypeNewSpringAnimation = @"builtin.springAnimation";
static NSString *const DEPatchPrototypeClassicAnimation = @"builtin.classicAnimation";
static NSString *const DEPatchPrototypeCubicAnimation = @"builtin.cubicAnimation";
static NSString *const DEPatchPrototypePoint = @"builtin.point";
static NSString *const DEPatchPrototypeGetPoint = @"builtin.getPoint";
static NSString *const DEPatchPrototypePoint3D = @"builtin.point3D";
static NSString *const DEPatchPrototypeSpacing = @"builtin.makeSpacingVec2";
static NSString *const DEPatchPrototypeVec4 = @"builtin.vec4";
static NSString *const DEPatchPrototypeOptionPicker = @"builtin.multiplexer";
static NSString *const DEPatchPrototypeOptionEquals = @"builtin.optionEquals";
static NSString *const DEPatchPrototypeOptionEquals2 = @"builtin.optionEquals2";
static NSString *const DEPatchPrototypeOptionSender = @"builtin.demultiplexer";
static NSString *const DEPatchPrototypeOptionSwitch = @"builtin.indexSwitch";
static NSString *const DEPatchPrototypeImage = @"builtin.image";
static NSString *const DEPatchPrototypeVideo = @"builtin.video";
static NSString *const DEPatchPrototypeSound = @"builtin.sound";
static NSString *const DEPatchPrototypeDataFile = @"builtin.dataFile";
static NSString *const DEPatchPrototypeKeyframes = @"builtin.keyframes";
static NSString *const DEPatchPrototypeIllustration = @"builtin.illustration"; // deprecated
static NSString *const DEPatchPrototypeSparkEffect = @"builtin.sparkEffect";
static NSString *const DEPatchPrototypeLottieAnimation = @"builtin.lottieAnimation";
static NSString *const DEPatchPrototypeModel3D = @"builtin.model3d";
static NSString *const DEPatchPrototypeVideoInfo = @"builtin.layer.videoInfo";
static NSString *const DEPatchPrototypeCamera = @"builtin.camera";
static NSString *const DEPatchPrototypeSoundPlayer = @"builtin.soundPlayer";
static NSString *const DEPatchPrototypeSparkPlayer = @"builtin.sparkPlayer";
static NSString *const DEPatchPrototypeWirelessBroadcaster = @"builtin.wirelessBroadcaster";
static NSString *const DEPatchPrototypeWirelessReceiver = @"builtin.wirelessReceiver";
static NSString *const DEPatchPrototypeMicrophone = @"builtin.microphone";
static NSString *const DEPatchPrototypeGroupInput = @"builtin.group.input";
static NSString *const DEPatchPrototypeGroupOutput = @"builtin.group.output";
static NSString *const DEPatchPrototypeSampleAndHold = @"builtin.sample";
static NSString *const DEPatchPrototypeOr = @"builtin.logic.or";
static NSString *const DEPatchPrototypeAnd = @"builtin.logic.and";

static NSString *const DEPatchPrototypeGradientBuilder = @"builtin.gradient.builder";

static NSString *const DEPatchPrototypeValueAtPath = @"builtin.structure.path";
static NSString *const DEPatchPrototypeValueAtIndex = @"builtin.structure.array.index";
static NSString *const DEPatchPrototypeObjectForKey = @"builtin.structure.dictionary.key";
static NSString *const DEPatchPrototypeSetValueForKey = @"builtin.structure.setObjectForKey";
static NSString *const DEPatchPrototypeSettingsJSON = @"origami.SettingsJSON";

static NSString *const DEPatchPrototypeAdd = @"builtin.math.add";
static NSString *const DEPatchPrototypeSubtract = @"builtin.math.sub";

static NSString *const DEPatchPrototypeLayerBinding = @"builtin.layer.binding";
static NSString *const DEPatchPrototypeLayerOutput = @"builtin.layer.outputBinding";
static NSString *const DEPatchPrototypeLayerInfo = @"builtin.layer.size";

static NSString *const DEPatchPrototypeBlurLayerEffect = @"builtin.blurLayerEffect";
static NSString *const DEPatchPrototypeBrightnessLayerEffect = @"builtin.brightnessLayerEffect";
static NSString *const DEPatchPrototypeContrastLayerEffect = @"builtin.contrastLayerEffect";
static NSString *const DEPatchPrototypeSaturationLayerEffect = @"builtin.saturationLayerEffect";
static NSString *const DEPatchPrototypeHueRotateLayerEffect = @"builtin.hueRotateLayerEffect";
static NSString *const DEPatchPrototypeInvertLayerEffect = @"builtin.invertLayerEffect";
static NSString *const DEPatchPrototypeSepiaLayerEffect = @"builtin.sepiaLayerEffect";
static NSString *const DEPatchPrototypeLayerEffectCombiner = @"builtin.layerEffectCombiner";
static NSString *const DEPatchPrototypeLuminanceToAlphaLayerEffect = @"builtin.luminanceToAlphaLayerEffect";

// Combiner template is what actually exists in the patch library. When inserting a combiner
// we change the prototype from the template to DEPatchPrototypeCombiner. This is to prevent our
// combiner from being upgraded as we mutate the ports/names when creating one
static NSString *const DEPatchPrototypeCombinerTemplate = @"builtin.layer.combiner";
static NSString *const DEPatchPrototypeCombiner = @"builtin.layer.combinerBinding";
static NSString *const DEPatchPrototypeKeyboard = @"builtin.keyboard";
static NSString *const DEPatchPrototypeDeviceOrientation = @"builtin.deviceOrientation";
static NSString *const DEPatchPrototypeDeviceInfo = @"builtin.deviceInfo";
static NSString *const DEPatchPrototypeDeviceMotion = @"builtin.motion";

static NSString *const DEPatchPrototypeComment = @"builtin.comment";

static NSString *const DEPatchPrototypeFaceDetection = @"builtin.faceDetection";

static NSString *const DEPatchPrototypeJavascript = @"builtin.javascript";
static NSString *const DEPatchPrototypeJavascriptExpression = @"builtin.javascript.expression";

static NSString *const DEPatchPrototypeWhenPrototypeStarts = @"builtin.pulseOnStart";

// Layer Patches
static NSString *const DEPatchPrototypeLayerGroup = @"builtin.layer.layer";
static NSString *const DEPatchPrototypeYogaGroup = @"builtin.layer.yoga"; // Deprecated, upgraded to group.
static NSString *const DEPatchPrototypeImageLayer = @"builtin.layer.image";
static NSString *const DEPatchPrototypeVideoLayer = @"builtin.layer.video";
static NSString *const DEPatchPrototypeHLSLayer = @"builtin.layer.hls";
static NSString *const DEPatchPrototypeKeyframes1Layer = @"builtin.layer.keyframes";
static NSString *const DEPatchPrototypeKeyframesLayer = @"builtin.layer.keyframes2";
static NSString *const DEPatchPrototypeLottieLayer = @"builtin.layer.lottie";
static NSString *const DEPatchPrototypeIllustrationLayer = @"builtin.layer.illustration"; // deprecated
static NSString *const DEPatchPrototypeModelLayer = @"builtin.layer.model"; // deprecated
static NSString *const DEPatchPrototypeColorFill = @"builtin.layer.fill";
static NSString *const DEPatchPrototypeParticleLayer = @"builtin.layer.particle";
static NSString *const DEPatchPrototypeShapeLayer = @"builtin.layer.shape";
static NSString *const DEPatchPrototypeRectangleLayer = @"builtin.layer.rectangle";
static NSString *const DEPatchPrototypeTextLayer = @"builtin.layer.text";
static NSString *const DEPatchPrototypeTextInputLayer = @"builtin.layer.textInput";
static NSString *const DEPatchPrototypeModel3DLayer = @"builtin.layer.model3d";
static NSString *const DEPatchPrototypeGroup3DLayer = @"builtin.layer.group3d";
static NSString *const DEPatchPrototypeInteraction = @"builtin.layer.interaction";
static NSString *const DEPatchPrototypeGesture = @"builtin.layer.gesture";
static NSString *const DEPatchPrototypeNewScroll = @"builtin.layer.scroll";
static NSString *const DEPatchPrototypeHover = @"builtin.layer.hover";
static NSString *const DEPatchPrototypeCircle = @"origami.Circle";
static NSString *const DEPatchPrototypeEllipse = @"builtin.layer.ellipse";
static NSString *const DEPatchPrototypeGradientFill = @"builtin.layer.gradient";
static NSString *const DEPatchPrototypeHitArea = @"origami.HitArea";
static NSString *const DEPatchPrototypeLayerPluginVariableFont = @"fake_builtin.layer.plugin.variableFont";
static NSString *const DEPatchPrototypeSublayerContainer =
  @"builtin.layer.sublayerPlaceholder"; // Sublayer Container initial name was Sublayer Placeholder", we are keeping the name t avoid breaking existing references.
// Perspective Group was originally named 3D Group; the prototype is kept to avoid breaking existing references.
static NSString *const DEPatchPrototypePerspectiveGroup = @"builtin.layer.scene3dgroup";
static NSString *const DEPatchPrototypeView3DLayer = @"builtin.layer.view3d";
static NSString *const DEPatchPrototypePlaceholderLayer = @"builtin.layer.placeholder";
static NSString *const DEPatchPrototypeStaticMapLayer = @"builtin.layer.staticMap";
static NSString *const DEPatchPrototypeMapViewLayer = @"builtin.layer.mapView";
static NSString *const DEPatchPrototypeShaderLayer = @"builtin.layer.shader";
static NSString *const DEPatchPrototypeCloneLayer = @"builtin.layer.clone";
static NSString *const DEPatchPrototypeReflectiveContainer = @"private.layer.reflectiveContainer";
static NSString *const DEPatchPrototypeReflectiveElement = @"private.layer.reflectiveElement";

// Prefix Strings

static NSString *const DEPatchPrototypeLocalComponentPrefix = @"com.facebook.local";
static NSString *const DEPatchPrototypeUserLibraryPrefix = @"local.";
static NSString *const DEPatchPrototypeVirtualSublayerPrefix = @"com.virtualSublayer";
static NSString *const DEPatchPrototypeStructuredPrefix = @"builtin.structure";
static NSString *const DEPatchPrototypeDataPrefix = @"builtin.data";
D_EXTERN BOOL DEPatchPrototypeIsVirtualSublayer(NSString *prototype);

// Patches built from patches
static NSString *const DEPatchPrototypeScroll = @"origami.LegacyScroll";
static NSString *const DEPatchPrototypeVelocity = @"origami.Velocity";
static NSString *const DEPatchPrototypePopSwitch = @"origami.PopSwitch";
static NSString *const DEPatchPrototypeProgressRing = @"origami.ProgressRing";
static NSString *const DEPatchPrototypeLongPress = @"origami.LongPress";
static NSString *const DEPatchPrototypeDoubleTap = @"origami.DoubleTap";
static NSString *const DEPatchPrototypeViewfinderLayer = @"origami.Viewfinder";
static NSString *const DEPatchPrototypeDrag = @"origami.Drag";

// Patches for Data.
static NSString *const DEPatchPrototypeDataKit = @"origami.DataKit";
static NSString *const DEPatchPrototypeGraphQL = @"origami.GraphQL";

// Platform patches
static NSString *const DEPatchPrototypeTextFieldiOS = @"ios.textField";

// Loop patches
static NSString *const DEPatchPrototypeLoopOldPrefix = @"builtin.loop";
static NSString *const DEPatchPrototypeLoopNewPrefix = @"origami.Loop";
static NSString *const DEPatchPrototypeLoopBuilder = @"builtin.loop.builder";
static NSString *const DEPatchPrototypeLoopFromArray = @"builtin.loop.fromArray";
static NSString *const DEPatchPrototypeLoopSelect = @"builtin.loop.selectReorder";

// Screen Patches - Add all new prototypes to DEPatchPrototypeScreens()!
static NSString *const DEPatchPrototypeScreeniOS = @"ios.Screen";
static NSString *const DEPatchPrototypeScreenAndroid = @"material.Screen";
static NSString *const DEPatchPrototypeScreenDesktop = @"desktop.Screen";
static NSString *const DEPatchPrototypeScreenTest = @"test.Screen";

// Variable + related patches
static NSString *const DEPatchPrototypeVariableDataGraphQLQuery = @"builtin.variableDataGraphQLQuery";

D_EXTERN NSArray<NSString *> *DEPatchPrototypeScreens();
D_EXTERN NSString *DEPatchPrototypeScreenForPlatform(NSString *platform);
D_EXTERN BOOL DEPatchPrototypeLocalComponent(NSString *prototype);

static NSString *const DEPatchPrototypeNetworkRequest = @"builtin.network.request";

static NSString *const DEPatchPrototypeWebSocketConnect = @"builtin.webSocket.connect";
static NSString *const DEPatchPrototypeWebSocketSend = @"builtin.webSocket.send";
static NSString *const DEPatchPrototypeWebSocketReceive = @"builtin.webSocket.receive";

static NSString *const DEPatchPrototypeDebugOutputLog = @"builtin.debugOutputLog";

D_EXTERN BOOL DEPatchPrototypeIsCombiner(NSString *prototype);
D_EXTERN BOOL DEPatchPrototypeIsLayerBinding(NSString *prototype);
NS_ASSUME_NONNULL_END
