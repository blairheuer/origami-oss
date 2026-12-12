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

#import "DEPatchExporter.h"

#import <Common/DBundleDocument.h>
#import <EditorLib/DEResourceManager.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchContainerValidator.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSString+DAdditions.h>
#import <Utils/NSURL+TempDirectory.h>
#import <diamond/foundation/layer_ports.h>

#import "DEPatchLibrary.h"
#import "DESharedPatchLibrary.h"

typedef NS_ENUM(NSUInteger, DEPatchExporterError) {
  DEPatchExporterErrorNoPatchesToExport,
  DEPatchExporterErrorFailedToValidate,
};

static NSString *const kDEPatchExporterErrorDomain = @"DEPatchExporterErrorDomain";

@implementation DEPatchExporter {
  DEEngineBridge *_engineBridge;
  dispatch_queue_t _exportQueue;
  NSURL *_cacheDirectory;
  DEResourceManager *_resourceManager;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _engineBridge = [DEEngineBridge newForExecution];
    _resourceManager = [[DEResourceManager alloc] initWithInitialDevice:nil document:nil];
    _cacheDirectory = [NSURL randomTempDirWithError:nil];
    _exportQueue = dispatch_queue_create("com.origami.patch-export", DISPATCH_QUEUE_SERIAL);
  }
  return self;
}

- (NSError *)errorWithCode:(NSUInteger)code description:(NSString *)description
{
  return [NSError errorWithDomain:kDEPatchExporterErrorDomain
                             code:code
                         userInfo:@{NSLocalizedDescriptionKey : description ?: @""}];
}

NSString *preferredFileNameForPrototypeName(NSString *const prototypeName, NSString *const documentType)
{
  const BOOL isBundle = [documentType isEqualToString:DDiamondBundleDocumentType];
  NSString *fileExtension = isBundle ? DDocumentBundleExtension : DDocumentOrigamiExtension;
  return [[prototypeName stringBySanitizingFileName] stringByAppendingPathExtension:fileExtension];
}

- (void)exportMainComponent:(DEComponentAndValues *)originalComponent
            asPreferredType:(NSString *)documentType
          localDependencies:(NSDictionary<NSString *, DEComponentAndValues *> *)localDependencies
       externalDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)externalDependencies
              patchExported:(void (^)(DEExternalComponent *exportedPatch, DDocument *document, NSError *error))exported
{
  void (^exportedOnMain)(DEExternalComponent *p, DDocument *document, NSError *e) =
    ^(DEExternalComponent *p, DDocument *document, NSError *e) {
      if (exported) {
        dispatch_async(dispatch_get_main_queue(), ^{
          exported(p, document, e);
        });
      }
    };

  // Short circuit if we have no patches to export
  if (originalComponent == nil) {
    exportedOnMain(nil,
                   nil,
                   [self errorWithCode:DEPatchExporterErrorNoPatchesToExport
                           description:@"Failed to find any patches for export"]);
    return;
  }

  dispatch_async(_exportQueue, ^{
    // For each patch model we want to perform certain pre-export steps
    DEComponent *updated = [originalComponent.component copy];

    // Add tags
    updated = [updated modelByAddingPortTags];

    NSString *prototypeName = [self _defaultPrototypeForPatch:updated];

    // Add prototype
    if (updated.isLocalComponent) {
      updated = [updated modelByChangingPrototype:prototypeName];
    }

    // Validate patches
    NSArray *errors = nil;
    DEComponentUpgradeResult *validated =
      [DEPatchContainerValidator validateContainer:updated
                                      staticValues:[DIdentifierDictionary dictionary]
                                         outErrors:&errors];
    if (validated.upgradedRootPatch != updated) {
      if (!validated) {
        // We failed to validate this patch so see what needs to happen next
        NSString *errorDesc = [NSString stringWithFormat:@"Failed to validate patch %@", updated.name];
        exportedOnMain(nil, nil, [self errorWithCode:DEPatchExporterErrorFailedToValidate description:errorDesc]);
        return;
      } else {
        // We were able to fix this issue, so reuse this patch
        updated = validated.upgradedRootPatch;
      }
    }

    // Validate duplicated tags
    // Helper function block to validate tags for a port array
    // Returns an error message for which port tags collided
    NSString * (^validateTags)(NSArray *ports) = ^(NSArray *ports) {
      NSMutableDictionary *usedPortsByTag = [NSMutableDictionary dictionary];
      for (DEPortModel *port in ports) {
        if (usedPortsByTag[@(port.tag)]) {
          DEPortModel *otherUsed = usedPortsByTag[@(port.tag)];
          diamond::engine::LayerPortInfo info = diamond::engine::infoForLayerPort((DELayerPortTag)port.tag);
          NSString *tagName = [NSString stringWithCString:info.displayName.c_str() encoding:NSUTF8StringEncoding];
          if (tagName.length > 0) {
            // Wrap in parenthesis and leave space before hand
            tagName = [@" (" stringByAppendingFormat:@"%@)", tagName];
          }
          return
            [NSString stringWithFormat:NSLocalizedString(@"\"%1$@\" and \"%2$@\" both have a port tag of %3$llu%4$@",
                                                         @"duplicate port tag error message"),
                                       port.name,
                                       otherUsed.name,
                                       port.tag,
                                       tagName];
        }
        usedPortsByTag[@(port.tag)] = port;
      }
      return (NSString *)nil;
    };

    // Inputs
    NSString *inputTagValidation = validateTags(updated.inputs);
    if (inputTagValidation) {
      NSString *errorDesc = [NSString
        stringWithFormat:
          NSLocalizedString(
            @"Patch %1$@ has duplicate input port tags. %2$@. Port tags should be unique as they are used to identify ports during upgrade.",
            nil),
          updated.name,
          inputTagValidation];
      NSError *error = [self errorWithCode:DEPatchExporterErrorFailedToValidate description:errorDesc];
      exportedOnMain(nil, nil, error);
      return;
    }

    // Outputs
    NSString *outputTagValidation = validateTags(updated.outputs);
    if (outputTagValidation) {
      NSString *errorDesc = [NSString
        stringWithFormat:
          NSLocalizedString(
            @"Patch %1$@ has duplicate output port tags. %2$@. Port tags should be unique as they are used to identify ports during upgrade.",
            nil),
          updated.name,
          outputTagValidation];
      NSError *error = [self errorWithCode:DEPatchExporterErrorFailedToValidate description:errorDesc];
      exportedOnMain(nil, nil, error);
      return;
    }

    DEComponentAndValues *updatedMainComponent =
      [[DEComponentAndValues alloc] initWithMain:updated
                                    staticValues:originalComponent.staticValues
                                       resources:originalComponent.resources];
    DEExternalComponent *component = [[DEExternalComponent alloc] initWithContainer:updatedMainComponent
                                                                  localDependencies:localDependencies
                                                               externalDependencies:externalDependencies];

    // Need to set the resource cache patch so it exports data files correctly
    [self->_engineBridge setResourceCachePath:self->_cacheDirectory completion:NULL];

    DEResourceManager *manager = [[DEResourceManager alloc] initWithInitialDevice:nil document:nil];
    manager.engineBridge = self->_engineBridge;
    manager.cacheDirectoryURL = self->_cacheDirectory;
    [manager blockMainThreadUploadResourcesToEngine:component.resourcesIncludingDependencies];

    // Serialize the patch
    [self->_engineBridge
      requestSerializedPatchForLibrary:component
                     localDependencies:localDependencies
                  externalDependencies:externalDependencies
                          fileMetadata:nil
                        withCompletion:^(NSDictionary<NSString *, id> *serialized, NSError *error) {
                          if (!serialized || error) {
                            // Convert the error to have the right domain
                            error = [self errorWithCode:error.code description:error.localizedDescription];
                            exportedOnMain(component, nil, error);
                            return;
                          }

                          // Convert into a document
                          DDocument *const bundle = [[DDocument alloc]
                            initWithSerialized:serialized
                                      fileType:documentType
                             preferredFilename:preferredFileNameForPrototypeName(prototypeName, documentType)
                                  documentInfo:nil
                             cacheDirectoryURL:self->_cacheDirectory
                            existingDiamondURL:
                              nil // TODO(t13961445): does this mean we're dropping resources that don't get shown in the renderer in exported components?
                            existingOrigamiURL:nil];

                          // We're done with this patch!
                          exportedOnMain(component, bundle, nil);
                        }];
  });
}

static NSString *camelCase(NSString *original)
{
  NSCharacterSet *unwanted = [NSCharacterSet whitespaceAndNewlineCharacterSet];
  NSArray *units = [original componentsSeparatedByCharactersInSet:unwanted];
  return [units componentsJoinedByString:@""];
}

- (NSString *)_defaultPrototypeForPatch:(DEPatchModel *)patch
{
  NSString *patchName = patch.name;
  NSString *username = NSUserName();
  NSString *camelCaseName = camelCase(patchName);
  return [NSString stringWithFormat:@"%@%@.%@", DEPatchPrototypeUserLibraryPrefix, username, camelCaseName];
}

@end
