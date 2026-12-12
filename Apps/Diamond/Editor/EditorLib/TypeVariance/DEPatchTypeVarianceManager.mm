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

#import "DEPatchTypeVarianceManager.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchInstance+JS.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValue+WireDefs.h>
#import <diamond/jscore/jsi_runtime.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchTypeVarianceManager {
  DEPatchLibrary *_patchLibrary;
  DEResourceManager *_resourceManager;
  DEPortValuesManager *_portValuesManager;
}

- (instancetype)initWithPatchLibrary:(DEPatchLibrary *)patchLibrary
                     resourceManager:(DEResourceManager *)resourceManager
                   portValuesManager:(DEPortValuesManager *)portValuesManager
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _patchLibrary = patchLibrary;
  _resourceManager = resourceManager;
  _portValuesManager = portValuesManager;

  return self;
}

- (BOOL)canChangeTypeOfPatch:(DEPatchInstance *)patchInstance
{
  if ([patchInstance.prototype isEqualToString:DEPatchPrototypeWirelessReceiver]) {
    return NO;
  }

  return [self supportedTypesForPatch:patchInstance].count > 1;
}

- (NSArray<DETypeInfo *> *)supportedTypesForPatch:(DEPatchInstance *)patchInstance
{
  if (!patchInstance) {
    return @[];
  }

  if (![patchInstance isJavaScript]) {
    return [_patchLibrary supportedTypesForPatch:patchInstance];
  }

  NSString *script = [self _javaScriptSourceForPatch:patchInstance];
  if (script.length == 0) {
    return @[];
  }

  using namespace diamond::js;

  auto runtime = JSIRuntime(0);
  std::string err;
  std::optional<diamond::engine::TypeInfo> preferredVariant = std::nullopt;
  if (DETypeInfo *preferredTypeInfo = patchInstance.javaScriptSelectedVariantTypeInfo) {
    preferredVariant = diamond::wireTypeInfoFromDETypeInfo(preferredTypeInfo);
  }

  auto patch = runtime.loadPatchFromScript(diamond::fromNSString(script), err, preferredVariant);
  if (patch == nullptr || !err.empty()) {
    DEReportWarning(@"Script was unable to be loaded for type variance resolution. Error:%s", err.c_str());
    return @[];
  }

  NSMutableArray<DETypeInfo *> *supportedTypes = [NSMutableArray arrayWithCapacity:patch->supportedVariants().size()];
  for (const auto &supportedVariant : patch->supportedVariants()) {
    DETypeInfo *typeInfo = diamond::DETypeInfoFromWireTypeInfo(supportedVariant);
    if (![supportedTypes containsObject:typeInfo]) {
      [supportedTypes addObject:typeInfo];
    }
  }
  return supportedTypes;
}

- (nullable NSString *)_javaScriptSourceForPatch:(DEPatchInstance *)patchInstance
{
  DEValueSubtype subtype = {.raw = diamond::engine::SubtypeGeneric};
  DETypeInfo *scriptTypeInfo = [DETypeInfo typeInfoWithType:DEValueType::SCRIPT subtype:subtype];
  DEPortModel *scriptPort = [patchInstance firstInputPortWithTypeInfo:scriptTypeInfo];
  if (!scriptPort) {
    return nil;
  }

  DEValue *value = [_portValuesManager valueGetterPortValueForPort:scriptPort];
  if (!value || value.opaqueValue == DEOpaqueInvalid) {
    return nil;
  }

  DEResourceInfo *resourceInfo = [_resourceManager resourceInfoForOpaque:value.opaqueValue];
  NSURL *fileURL = [resourceInfo URLForType:DEResourceInfoURLTypeFile];
  NSString *script = nil;
  if (fileURL) {
    NSError *readError = nil;
    script = [NSString stringWithContentsOfURL:fileURL encoding:NSUTF8StringEncoding error:&readError];
    if (!script) {
      DEReportWarning(@"Failed to read JavaScript resource %@. Error:%@", fileURL, readError.localizedDescription);
    }
  }

  if (!script) {
    NSString *extension = fileURL.pathExtension;
    if (extension.length == 0) {
      extension = resourceInfo.name.pathExtension;
    }
    NSData *cachedData = [_resourceManager readDataFromCacheForID:value.opaqueValue extension:extension];
    if (cachedData) {
      script = [[NSString alloc] initWithData:cachedData encoding:NSUTF8StringEncoding];
    }
  }
  return script;
}

@end

NS_ASSUME_NONNULL_END
