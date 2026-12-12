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

#if TARGET_OS_OSX

#import "DRPreviewClientService.h"

#import <DEDevice/DEDeviceInfo.h>
#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchPasteboard+Serialization.h>
#import <Model/DEValue.h>
#import <Renderer/DRPreviewServiceProtocol.h>
#import <Utils/NSDictionary+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRPreviewClientService {
  NSXPCConnection *_serviceConnection;
  id<DRPreviewServiceProtocol> _service;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  NSXPCInterface *interface = [NSXPCInterface interfaceWithProtocol:@protocol(DRPreviewServiceProtocol)];

  _serviceConnection = [[NSXPCConnection alloc] initWithServiceName:@"com.facebook.OrigamiPreviewXPC"];
  _serviceConnection.remoteObjectInterface = interface;
  [_serviceConnection resume];

  return self;
}

- (void)queryStatus:(void (^)(NSNumber *))completionBlock
{
  if (_service == nil) {
    _service = [_serviceConnection remoteObjectProxyWithErrorHandler:^(NSError *err) {
      completionBlock(@NO);
    }];
  }
  [_service queryStatus:completionBlock];
}

- (void)_previewFromGraph:(DEPatchGraph *)graph
                hierarchy:(DELayerHierarchy *)hierarchy
                   values:(DIdentifierDictionary<DEValue *> *)values
                resources:(NSArray<DEResourceInfo *> *)resources
       externalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)externalComponents
       documentComponents:(NSDictionary<NSString *, DEComponentAndValues *> *)documentComponents
                   device:(DEDeviceInfo *)device
               completion:(void (^)(NSData *_Nullable))completionBlock
{
  auto resourceDestination = [NSURL
    URLWithString:
      @"/"]; // This parameter is currently not needed, but could be needed if this preview needs to work on a different context.

  // HACK: For previews to work we need to send at least one value
  // otherwise in the inner workings of the preview generator when setting the values and values are empty
  // the completion block never gets called, thus failing the preview generation.
  // This is mostly a very edge-case of a component with all default values which is uncommon.
  if (values.count == 0) {
    values = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithFloat:0.] forIdentifier:0];
  }
  auto info = [[DEPatchPasteboard alloc] initWithGraph:graph
                                             hierarchy:hierarchy
                                                values:values
                                             resources:resources
                                    resourcesCachePath:resourceDestination
                                    externalComponents:externalComponents
                                    documentComponents:documentComponents];

  if (_service == nil) {
    _service = [_serviceConnection remoteObjectProxyWithErrorHandler:^(NSError *err) {
      completionBlock(nil);
    }];
  }

  auto dt = [info serializedData];
  auto dv = [device serialized];
  if (!dt || !dv) {
    completionBlock(nil);
  }
  [_service previewFromSerializedComposition:dt serializedDevice:dv replyImageData:completionBlock];
}

- (void)previewRootOfComposition:(DEComposition *)composition
                          values:(DIdentifierDictionary<DEValue *> *)staticValues
                       resources:(NSArray<DEResourceInfo *> *)resources
                          device:(DEDeviceInfo *)device
                      completion:(void (^)(NSData *_Nullable))completionBlock
{
  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
    // Ignore values and resources for this case.
    // All values and resources are being passed for the main composition
    // Then the server side also ignores this values.
    NSDictionary<NSString *, DEComponentAndValues *> *components = [composition.legacyDocumentComponents
      mapObjects:^id(__unused NSString *key, DEComponent *value, __unused BOOL *stop) {
        return [[DEComponentAndValues alloc] initWithMain:value
                                             staticValues:[DIdentifierDictionary new]
                                                resources:[DIdentifierDictionary new]];
      }];

    [self _previewFromGraph:composition.root.patchGraph
                  hierarchy:composition.root.layerHierarchy
                     values:staticValues
                  resources:resources
         externalComponents:composition.legacyExternalComponents
         documentComponents:components
                     device:device
                 completion:completionBlock];
  });
}

- (void)previewComponent:(DEExternalComponent *)component
                  device:(DEDeviceInfo *)device
              completion:(void (^)(NSData *_Nullable))completionBlock
{
  auto __weak weakSelf = self;

  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
    const auto identifier = DEIdentifierCreate();
    auto instance = [component newInstanceWithIdentifier:identifier];
    auto layer = [[DELayer alloc] initWithIdentifier:identifier sublayers:@[] maskedLayers:@[]];

    [weakSelf _previewFromGraph:[DEPatchGraph patchGraphWithPatches:@[ instance ] connections:@[]]
                      hierarchy:[[DELayerHierarchy alloc] initWithTopLayers:@[ layer ]]
                         values:component.staticValuesIncludingDependencies
                      resources:component.resources.allValues
             externalComponents:component.directDependencies
             documentComponents:@ {component.container.component.prototype : component.container}
                         device:device
                     completion:completionBlock];
  });
}

@end

NS_ASSUME_NONNULL_END

#endif
