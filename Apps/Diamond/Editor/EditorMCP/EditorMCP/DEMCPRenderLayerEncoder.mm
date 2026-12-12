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

#import "DEMCPRenderLayerEncoder.h"

#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEngineValueJSON.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEPatchIndexPathModel.h>
#import <diamond/foundation/layer_effects.h>
#import <diamond/foundation/render_layer_enums_generated.h>
#import <diamond/foundation/render_layer_settings_generated.h>
#import <diamond/foundation/text_attributes.h>
#import <diamond/foundation/text_settings.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

static NSString *_string(const std::string &string)
{
  return diamond::toNSString(string) ?: @"";
}

static NSString *_enumName(const char *name)
{
  NSString *const string = name ? [NSString stringWithUTF8String:name] : nil;
  return string ?: @"";
}

static NSDictionary<NSString *, NSNumber *> *_vec2(const FloatVec2 &vector, NSString *x, NSString *y)
{
  return @{x : @(vector.x), y : @(vector.y)};
}

static NSDictionary<NSString *, NSNumber *> *_vec3(const FloatVec3 &vector)
{
  return @{@"X" : @(vector.x), @"Y" : @(vector.y), @"Z" : @(vector.z)};
}

static NSDictionary<NSString *, NSNumber *> *_vec4(const FloatVec4 &vector, NSArray<NSString *> *labels)
{
  return @{labels[0] : @(vector.x), labels[1] : @(vector.y), labels[2] : @(vector.z), labels[3] : @(vector.w)};
}

static id _unstructured(const Unstructured &unstructured)
{
  return diamond::jsonFromUnstructured(unstructured) ?: [NSNull null];
}

static id _unstructuredMap(const Unstructured::Map &map)
{
  return _unstructured(Unstructured(map));
}

static id _location(const PatchIndexPath &path, DEModelController *modelController)
{
  return DEMCPLocationOfPatchPath([DEPatchIndexPathModel modelWithEnginePatchIndexPath:path], modelController)
    ?: [NSNull null];
}

static NSDictionary<NSString *, id> *_shadow(const ShadowSettings &shadow)
{
  return @{
    @"opacity" : @(shadow.opacity),
    @"radius" : @(shadow.radius),
    @"offset" : _vec2(shadow.offset, @"X", @"Y"),
    @"color" : DEMCPGradientColorJSON(shadow.color),
  };
}

static NSDictionary<NSString *, id> *_stroke(const StrokeSettings &stroke)
{
  return @{
    @"strokeColor" : DEMCPGradientColorJSON(stroke.strokeColor),
    @"strokeWidth" : @(stroke.strokeWidth),
    @"strokeStart" : @(stroke.strokeStart),
    @"strokeEnd" : @(stroke.strokeEnd),
    @"lineCap" : _enumName(EnumNameLineCap(stroke.lineCap)),
    @"borderPosition" : _enumName(EnumNameBorderPosition(stroke.borderPosition)),
    @"lineJoin" : _enumName(EnumNameLineJoin(stroke.lineJoin)),
  };
}

static NSDictionary<NSString *, id> *_particles(const ParticleLayer &particles)
{
  return @{
    @"lifetime" : @(particles.lifetime),
    @"birthrate" : @(particles.birthrate),
    @"velocity" : @(particles.velocity),
    @"velocityRange" : @(particles.velocityRange),
    @"angle" : @(particles.angle),
    @"angleRange" : @(particles.angleRange),
    @"acceleration" : _vec3(particles.acceleration),
    @"colorChange" : DEMCPGradientColorJSON(particles.colorChange),
    @"scaleChange" : @(particles.scaleChange),
    @"randomSeed" : @(particles.randomSeed),
  };
}

static NSDictionary<NSString *, id> *_video(const VideoSettings &video)
{
  return @{
    @"currentTime" : @(video.currentTime),
    @"duration" : @(video.duration),
    @"naturalSize" : _vec2(video.naturalSize, @"W", @"H"),
    @"playing" : @(video.playing),
    @"scrubbing" : @(video.scrubbing),
    @"rate" : @(video.rate),
    @"volume" : @(video.volume),
    @"loop" : @(video.loop),
    @"playbackType" : _enumName(EnumNameVideoPlaybackType(video.playbackType)),
    @"HLSURL" : _string(video.HLSURL),
    @"vectorData" : _unstructured(video.vectorData),
    @"scrubTime" : @(video.scrubTime),
  };
}

static NSDictionary<NSString *, id> *_blur(const BlurSettings &blur)
{
  return @{
    @"radius" : @(blur.radius),
    @"saturation" : @(blur.saturation),
    @"marginWidth" : @(blur.marginWidth),
    @"scale" : @(blur.scale)
  };
}

static NSDictionary<NSString *, id> *_text(const TextSettings &text)
{
  return @{
    @"text" : _string(text.text),
    @"fontName" : _string(text.fontName),
    @"fontDescriptor" : _unstructured(text.fontDescriptor),
    @"fontSize" : @(text.fontSize),
    @"characterSpacing" : @(text.characterSpacing),
    @"lineHeight" : @(text.lineHeight),
    @"paragraphSpacing" : @(text.paragraphSpacing),
    @"alignment" : _enumName(EnumNameTextAlignment(text.alignment)),
    @"verticalAlignment" : _enumName(EnumNameVerticalAlignment(text.verticalAlignment)),
    @"decoratorStyle" : _enumName(EnumNameTextDecoratorStyle(text.decoratorStyle)),
    @"textTransform" : _enumName(EnumNameTextTransformType(text.textTransform)),
    @"link" : _string(text.link),
    @"attributes" : _unstructured(text.attributes.asUnstructured()),
    @"layoutCapHeightBaseline" : @(text.layoutCapHeightBaseline),
    @"truncation" : _enumName(EnumNameTextTruncation(text.truncation)),
  };
}

static NSDictionary<NSString *, id> *_mapSnapshot(const MapSnapshotSettings &map)
{
  return @{
    @"center" : _vec2(map.center, @"X", @"Y"),
    @"span" : _vec2(map.span, @"X", @"Y"),
    @"showPointsOfInterest" : @(map.showPointsOfInterest),
    @"appearance" : _enumName(EnumNameAppearanceTheme(map.appearance)),
  };
}

static NSDictionary<NSString *, id> *_mapView(const MapViewSettings &map)
{
  return @{
    @"center" : _vec2(map.center, @"X", @"Y"),
    @"span" : _vec2(map.span, @"X", @"Y"),
    @"annotations" : _unstructured(map.annotations),
    @"configuration" : _enumName(EnumNameMapViewConfiguration(map.configuration)),
    @"showPointsOfInterest" : @(map.showPointsOfInterest),
    @"showScale" : @(map.showScale),
    @"showCompass" : @(map.showCompass),
    @"userLocationMode" : _enumName(EnumNameMapViewUserLocationMode(map.userLocationMode)),
    @"appearance" : _enumName(EnumNameAppearanceTheme(map.appearance)),
  };
}

static NSDictionary<NSString *, id> *_shader(const ShaderSettings &shader)
{
  return @ {
    @"skslSource" : _string(shader.skslSource),
    @"metalSource" : _string(shader.metalSource),
    @"uniforms" : _unstructured(shader.uniforms)
  };
}

static NSDictionary<NSString *, id> *_view3D(const View3DSettings &view, id imageBasedLighting)
{
  return @{
    @"imageBasedLighting" : imageBasedLighting,
    @"imageBasedLightingIntensity" : @(view.imageBasedLightingIntensity),
    @"showImageBasedLightingBackground" : @(view.showImageBasedLightingBackground),
    @"cameraProjectionType" : @(view.cameraProjectionType),
    @"fieldOfView" : @(view.fieldOfView),
    @"cameraNear" : @(view.cameraNear),
    @"cameraFar" : @(view.cameraFar),
    @"cameraPosition" : _vec3(view.cameraPosition),
    @"cameraRotation" : _vec3(view.cameraRotation),
    @"imageBasedLightingEnabled" : @(view.imageBasedLightingEnabled),
  };
}

static NSDictionary<NSString *, id> *_model3DPlayback(const Model3DPlaybackSettings &playback)
{
  return @{
    @"playing" : @(playback.playing),
    @"rate" : @(playback.rate),
    @"loop" : @(playback.loop),
    @"scrubbing" : @(playback.scrubbing),
    @"scrubTime" : @(playback.scrubTime),
    @"animationIndex" : @(playback.animationIndex),
  };
}

static NSArray<id> *_layerEffects(const LayerEffects &effects)
{
  return diamond::NSArrayWriter(effects.effects,
                                [](const LayerEffect &effect) { return _unstructured(effect.asUnstructured()); });
}

NSString *DEMCPRenderLayerTypeName(RenderLayerType type)
{
  NSString *name = [_enumName(EnumNameRenderLayerType(type)) lowercaseString];
  if ([name hasPrefix:@"private_"]) {
    name = [name substringFromIndex:@"private_".length];
  }
  NSArray<NSString *> *const words = [name componentsSeparatedByString:@"_"];
  NSMutableString *const camel = [NSMutableString stringWithString:words.firstObject ?: @""];
  for (NSUInteger index = 1; index < words.count; index++) {
    [camel appendString:words[index].capitalizedString];
  }
  return camel;
}

NSDictionary<NSString *, id> *DEMCPRenderLayerProperties(const RenderLayer &layer, DEModelController *modelController)
{
  static const RenderLayer defaults {};
  NSArray<NSString *> *const cornerLabels = @[ @"TL", @"TR", @"BL", @"BR" ];
  NSArray<NSString *> *const edgeLabels = @[ @"T", @"R", @"B", @"L" ];
  NSMutableDictionary<NSString *, id> *const properties = [NSMutableDictionary dictionary];
  // Adds the property unless it reads the same as on a new RenderLayer.
  const auto add = [properties](NSString *key, id value, id defaultValue) {
    if (![value isEqual:defaultValue]) {
      properties[key] = value;
    }
  };
  DECompactIdentifierRegistry *const resources = [modelController compactIdentifierRegistryForResources];
  const auto resource = [resources](ID identifier) -> id {
    NSString *const name = [resources compactStringForIdentifier:identifier];
    return name ? @ {@"resource" : name} : @(identifier);
  };

  add(@"enable", @(layer.enable), @(defaults.enable));
  add(@"isOcclusionCulled", @(layer.isOcclusionCulled), @(defaults.isOcclusionCulled));
  add(@"hitTest", @(layer.hitTest), @(defaults.hitTest));
  add(@"wantsHover", @(layer.wantsHover), @(defaults.wantsHover));
  add(@"isPartOfLayoutSystem", @(layer.isPartOfLayoutSystem), @(defaults.isPartOfLayoutSystem));
  add(@"position", _vec3(layer.position), _vec3(defaults.position));
  add(@"origin", _vec2(layer.origin, @"X", @"Y"), _vec2(defaults.origin, @"X", @"Y"));
  add(@"relativeTo", _vec2(layer.relativeTo, @"X", @"Y"), _vec2(defaults.relativeTo, @"X", @"Y"));
  add(@"size", _vec2(layer.size, @"W", @"H"), _vec2(defaults.size, @"W", @"H"));
  add(@"pivot", _vec3(layer.pivot), _vec3(defaults.pivot));
  add(@"rotation", _vec3(layer.rotation), _vec3(defaults.rotation));
  add(@"backgroundColor",
      DEMCPGradientColorJSON(layer.backgroundColor),
      DEMCPGradientColorJSON(defaults.backgroundColor));
  add(@"opacity", @(layer.opacity), @(defaults.opacity));
  add(@"scale", _vec3(layer.scale), _vec3(defaults.scale));
  add(@"cornerRadius", _vec4(layer.cornerRadius, cornerLabels), _vec4(defaults.cornerRadius, cornerLabels));
  add(@"smoothCorners", @(layer.smoothCorners), @(defaults.smoothCorners));
  add(@"blendMode", _enumName(EnumNameBlendMode(layer.blendMode)), _enumName(EnumNameBlendMode(defaults.blendMode)));
  add(@"alignmentInsets", _vec4(layer.alignmentInsets, edgeLabels), _vec4(defaults.alignmentInsets, edgeLabels));
  if (layer.contents != IDInvalid) {
    properties[@"contents"] = resource(layer.contents);
  }
  add(@"contentMode",
      _enumName(EnumNameContentMode(layer.contentMode)),
      _enumName(EnumNameContentMode(defaults.contentMode)));
  add(@"foregroundColor",
      DEMCPGradientColorJSON(layer.foregroundColor),
      DEMCPGradientColorJSON(defaults.foregroundColor));
  if (!layer.maskLayerPath.empty()) {
    properties[@"maskLayer"] = _location(layer.maskLayerPath, modelController);
  }
  if (layer.shadow) {
    properties[@"shadow"] = _shadow(*layer.shadow);
  }
  if (layer.particles) {
    properties[@"particles"] = _particles(*layer.particles);
  }
  if (layer.stroke) {
    properties[@"stroke"] = _stroke(*layer.stroke);
  }
  if (layer.path) {
    properties[@"path"] = DEMCPPathJSON(*layer.path);
  }
  if (layer.gradient) {
    properties[@"gradient"] = DEMCPGradientColorJSON(layer.gradient->gradient);
  }
  if (layer.video) {
    properties[@"video"] = _video(*layer.video);
  }
  if (layer.blur) {
    properties[@"blur"] = _blur(*layer.blur);
  }
  if (layer.text) {
    properties[@"text"] = _text(*layer.text);
  }
  if (layer.mapSnapshot) {
    properties[@"mapSnapshot"] = _mapSnapshot(*layer.mapSnapshot);
  }
  if (layer.mapView) {
    properties[@"mapView"] = _mapView(*layer.mapView);
  }
  if (!layer.reflectiveProps.empty()) {
    properties[@"reflectiveProps"] = _unstructuredMap(layer.reflectiveProps);
  }
  add(@"reflectiveContainerSmoothness",
      @(layer.reflectiveContainerSmoothness),
      @(defaults.reflectiveContainerSmoothness));
  if (!layer.reflectiveContainerProps.empty()) {
    properties[@"reflectiveContainerProps"] = _unstructuredMap(layer.reflectiveContainerProps);
  }
  add(@"reflectiveContainerGaussianRadius",
      @(layer.reflectiveContainerGaussianRadius),
      @(defaults.reflectiveContainerGaussianRadius));
  add(@"reflectiveElementOperation", @(layer.reflectiveElementOperation), @(defaults.reflectiveElementOperation));
  add(@"perspective", @(layer.perspective), @(defaults.perspective));
  add(@"sceneOrigin", _vec3(layer.sceneOrigin), _vec3(defaults.sceneOrigin));
  add(@"sceneRotation", _vec3(layer.sceneRotation), _vec3(defaults.sceneRotation));
  add(@"isInsideScene3DGroup", @(layer.isInsideScene3DGroup), @(defaults.isInsideScene3DGroup));
  if (layer.shader) {
    properties[@"shader"] = _shader(*layer.shader);
  }
  if (layer.view3D) {
    properties[@"view3D"] = _view3D(
      *layer.view3D,
      layer.view3D->imageBasedLightingId != IDInvalid ? resource(layer.view3D->imageBasedLightingId) : [NSNull null]);
  }
  add(@"model3DOrigin", _vec3(layer.model3DOrigin), _vec3(defaults.model3DOrigin));
  add(@"model3DOriginRotation", _vec3(layer.model3DOriginRotation), _vec3(defaults.model3DOriginRotation));
  add(@"model3DOriginScale", @(layer.model3DOriginScale), @(defaults.model3DOriginScale));
  add(@"model3DOriginOrientation", @(layer.model3DOriginOrientation), @(defaults.model3DOriginOrientation));
  if (layer.model3DPlayback) {
    properties[@"model3DPlayback"] = _model3DPlayback(*layer.model3DPlayback);
  }
  add(@"setup3D", @(layer.setup3D), @(defaults.setup3D));
  if (layer.contentLayerEffects && !layer.contentLayerEffects->effects.empty()) {
    properties[@"contentLayerEffects"] = _layerEffects(*layer.contentLayerEffects);
  }
  add(@"masksToBounds", @(layer.masksToBounds), @(defaults.masksToBounds));
  add(@"standardShape",
      _enumName(EnumNameStandardShape(layer.standardShape)),
      _enumName(EnumNameStandardShape(defaults.standardShape)));
  add(@"shouldSizeToParentWidth", @(layer.shouldSizeToParentWidth), @(defaults.shouldSizeToParentWidth));
  add(@"shouldSizeToParentHeight", @(layer.shouldSizeToParentHeight), @(defaults.shouldSizeToParentHeight));
  add(@"widthIsAuto", @(layer.widthIsAuto), @(defaults.widthIsAuto));
  add(@"heightIsAuto", @(layer.heightIsAuto), @(defaults.heightIsAuto));
  add(@"lastDirtiedEngineFrame", @(layer.lastDirtiedEngineFrame), @(defaults.lastDirtiedEngineFrame));
  if (!layer.cloneSourceLayerPath.empty()) {
    properties[@"cloneSourceLayer"] = _location(layer.cloneSourceLayerPath, modelController);
  }
  return properties;
}

NS_ASSUME_NONNULL_END
