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

#import "DESKSLShaderPatchEditor.h"

#import <ComponentInfoLib/DESKSLStaticShaderPorts.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchEditorDataShaderPrompt.h>
#import <Model/DEPatchInstance+Shader.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <diamond/foundation/layer_ports.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESKSLShaderPatchEditor

+ (NSString *)loadShaderSourceForPatchIdentifier:(DEIdentifier)patchIdentifier
                                          editor:(DEEditor *)editor
                                 editorInterface:(id<DEEditorControllerInterface>)editorInterface
{
  DEPatchInstance *patch = [editor.currentContainer findPatchWithIdentifier:patchIdentifier];
  if (!patch) {
    return @"// Error: Could not find patch\n";
  }

  DEPortModel *skslPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
  if (!skslPort) {
    return @"// Error: Could not find shader source port\n";
  }

  DEValue *value = [editorInterface valueForPort:skslPort ofPatch:patch];
  if (!value) {
    return skslPort.defaultValue.stringValue ?: @"";
  }

  return value.stringValue ?: @"";
}

+ (NSString *)defaultShaderSourceForPatchIdentifier:(DEIdentifier)patchIdentifier editor:(DEEditor *)editor
{
  DEPatchInstance *const patch = [editor.currentContainer findPatchWithIdentifier:patchIdentifier];
  DEPortModel *const skslPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
  return skslPort.defaultValue.stringValue ?: @"";
}

+ (DESKSLCompilationResult *)compileAndApplySource:(NSString *)source
                                 toPatchIdentifier:(DEIdentifier)patchIdentifier
                                            editor:(DEEditor *)editor
{
  DESKSLCompilationResult *const result = [DESKSLCompiler compileSource:source];
  DEPatchInstance *const patch = [self _currentPatchForIdentifier:patchIdentifier editor:editor];
  DEInsertionModel *const insertionModel = patch ? [self insertionModel:editor.currentContainerInsertionModel
                                                        byStoringSource:source
                                                            compilation:result
                                                               forPatch:patch]
                                                 : nil;
  if (insertionModel) {
    [editor insertInsertionModel:insertionModel];
  }
  return result;
}

+ (nullable DEInsertionModel *)insertionModel:(DEInsertionModel *)insertionModel
                              byStoringSource:(NSString *)source
                                  compilation:(DESKSLCompilationResult *)compilation
                                     forPatch:(DEPatchInstance *)patch
{
  DESKSLStaticShaderPorts *const staticPorts = [self _findStaticShaderPortsInPatch:patch];
  if (!staticPorts) {
    return nil;
  }
  NSString *const metalSource = compilation.success ? compilation.metalSource : nil;
  NSString *const uniformsJSON = compilation.success ? compilation.uniformsJSON : nil;
  NSMutableDictionary<NSNumber *, DEValue *> *const values =
    [self _buildPortValuesWithStaticPorts:staticPorts
                             uniformsPort:[self _findUniformsPortInPatch:patch]
                               skslSource:source
                              metalSource:metalSource
                             uniformsJSON:uniformsJSON];
  DEPatchInstance *const updatedPatch = [self _updatePatchPortsIfNeeded:patch
                                                           uniformsJSON:uniformsJSON
                                                               hasError:!compilation.success];
  DEInsertionModel *result =
    [insertionModel insertionModelWithValues:[insertionModel.values dictionaryByAddingDictionary:values]];
  if (updatedPatch != patch) {
    result = [result insertionModelWithPatch:[result.patch modelWithUpdate:updatedPatch]];
  }
  return result;
}

+ (void)storeShaderPrompt:(DEPatchEditorDataShaderPrompt *)prompt
       forPatchIdentifier:(DEIdentifier)patchIdentifier
                   editor:(DEEditor *)editor
{
  DEPatchInstance *const patch = [self _currentPatchForIdentifier:patchIdentifier editor:editor];
  if (!patch) {
    return;
  }

  DEPatchEditorData *const editorData = patch.editorData ?: [DEPatchEditorData emptyRootEditorData];
  DEPatchInstance *const updatedPatch = [patch modelByApplyingEditorData:[editorData withShaderPrompt:prompt]];

  DEInsertionModel *insertionModel = editor.currentContainerInsertionModel;
  insertionModel = [insertionModel insertionModelWithPatch:[insertionModel.patch modelWithUpdate:updatedPatch]];
  [editor insertInsertionModel:insertionModel];
}

+ (nullable DEPatchInstance *)_currentPatchForIdentifier:(DEIdentifier)patchIdentifier editor:(DEEditor *)editor
{
  return [editor.currentContainer findPatchWithIdentifier:patchIdentifier];
}

+ (nullable DESKSLStaticShaderPorts *)_findStaticShaderPortsInPatch:(DEPatchInstance *)patch
{
  DEPortModel *skslPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
  if (!skslPort) {
    return nil;
  }

  DEPortModel *metalPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_METAL_SOURCE];
  return [[DESKSLStaticShaderPorts alloc] initWithSkslPort:skslPort metalPort:metalPort];
}

+ (nullable DEPortModel *)_findUniformsPortInPatch:(DEPatchInstance *)patch
{
  return [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_UNIFORMS];
}

+ (NSMutableDictionary<NSNumber *, DEValue *> *)_buildPortValuesWithStaticPorts:(DESKSLStaticShaderPorts *)staticPorts
                                                                   uniformsPort:(nullable DEPortModel *)uniformsPort
                                                                     skslSource:(NSString *)skslSource
                                                                    metalSource:(nullable NSString *)metalSource
                                                                   uniformsJSON:(nullable NSString *)uniformsJSON
{
  NSMutableDictionary<NSNumber *, DEValue *> *values = [NSMutableDictionary dictionary];

  values[@(staticPorts.skslPort.identifier)] = [DEValue valueWithString:skslSource];

  DEPortModel *metalPort = staticPorts.metalPort;
  if (metalPort) {
    values[@(metalPort.identifier)] = [DEValue valueWithString:metalSource ?: @""];
  }

  if (uniformsPort) {
    values[@(uniformsPort.identifier)] = [DEValue valueWithString:uniformsJSON ?: @""];
  }

  return values;
}

+ (DEPatchInstance *)_updatePatchPortsIfNeeded:(DEPatchInstance *)patch
                                  uniformsJSON:(nullable NSString *)uniformsJSON
                                      hasError:(BOOL)hasError
{
  if (hasError || uniformsJSON.length == 0) {
    return patch;
  }

  NSString *portError = nil;
  DEPatchInstance *patchWithPorts = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:&portError];
  return patchWithPorts ?: patch;
}

@end

NS_ASSUME_NONNULL_END
