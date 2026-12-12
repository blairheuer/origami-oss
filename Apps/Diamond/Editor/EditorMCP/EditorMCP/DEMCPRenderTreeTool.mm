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

#import "DEMCPRenderTreeTool.h"

#include <vector>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+RuntimeValues.h>
#import <EditorLib/DERenderStateSnapshot.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <EditorMCP/DEMCPRenderLayerEncoder.h>
#import <EditorMCP/DEMCPToolAnswer.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

static const int64_t kDEMCPRenderTreeTimeoutSeconds = 5;

NS_ASSUME_NONNULL_BEGIN

/// `{ id, name, gone, container, path, loop, type, …properties }` for a layer. `container` and `path` only when they
/// differ from `parentLocation` (where a component instance starts); `loop` when the layer is a loop copy.
static NSDictionary<NSString *, id> *_layerEntry(const RenderLayer &layer,
                                                 NSDictionary<NSString *, id> *location,
                                                 NSDictionary<NSString *, id> *_Nullable parentLocation,
                                                 BOOL showLoop,
                                                 DEModelController *modelController)
{
  NSMutableDictionary<NSString *, id> *const entry = [NSMutableDictionary dictionary];
  entry[@"id"] = location[@"patch"];
  entry[@"name"] = location[@"name"];
  entry[@"gone"] = location[@"gone"];
  const BOOL sameContainer = parentLocation && [parentLocation[@"container"] isEqual:location[@"container"]] &&
    (parentLocation[@"path"] == location[@"path"] || [parentLocation[@"path"] isEqual:location[@"path"]]);
  if (!sameContainer) {
    entry[@"container"] = location[@"container"];
    entry[@"path"] = location[@"path"];
    entry[@"pathFromMain"] = location[@"pathFromMain"];
  }
  if (showLoop) {
    entry[@"loop"] = @(layer.layerPath.lastLoopIndex());
  }
  entry[@"type"] = DEMCPRenderLayerTypeName(layer.type);
  [entry addEntriesFromDictionary:DEMCPRenderLayerProperties(layer, modelController)];
  return entry;
}

/// The nodes for sibling hierarchies, front to back.
static NSArray<NSDictionary<NSString *, id> *> *_nodes(const std::vector<RenderLayerHierarchy> &hierarchies,
                                                       NSDictionary<NSString *, id> *_Nullable parentLocation,
                                                       const RenderState &renderState,
                                                       DEModelController *modelController)
{
  NSCountedSet<NSNumber *> *const patchIDs = [NSCountedSet set];
  for (const auto &hierarchy : hierarchies) {
    [patchIDs addObject:@(hierarchy.layerPath.lastPatchID())];
  }
  NSArray<NSDictionary<NSString *, id> *> *const backToFront =
    diamond::NSArrayWriter(hierarchies, [&](const RenderLayerHierarchy &hierarchy) {
      const RenderLayer &layer = renderState.getLayerMustCheckIfValid(hierarchy.layerPath);
      NSDictionary<NSString *, id> *const location =
        DEMCPLocationOfPatchPath([DEPatchIndexPathModel modelWithEnginePatchIndexPath:hierarchy.layerPath],
                                 modelController)
        ?: @ {};
      const BOOL showLoop =
        hierarchy.layerPath.lastLoopIndex() > 0 || [patchIDs countForObject:@(hierarchy.layerPath.lastPatchID())] > 1;
      NSMutableDictionary<NSString *, id> *const node =
        layer.isValid() ? [_layerEntry(layer, location, parentLocation, showLoop, modelController) mutableCopy] : [@{
          @"id" : location[@"patch"] ?: [NSNull null],
          @"missing" : @YES
        } mutableCopy];
      NSArray<NSDictionary<NSString *, id> *> *const masked =
        _nodes(hierarchy.maskedLayers, location, renderState, modelController);
      if (masked.count > 0) {
        node[@"masked"] = masked;
      }
      NSArray<NSDictionary<NSString *, id> *> *const children =
        _nodes(hierarchy.sublayers, location, renderState, modelController);
      if (children.count > 0) {
        node[@"children"] = children;
      }
      return node;
    });
  // The engine lists sublayers back to front, the order the renderer adds them in.
  return backToFront.reverseObjectEnumerator.allObjects;
}

static NSDictionary<NSString *, id> *_fullTree(const RenderState &renderState, DEModelController *modelController)
{
  const RenderLayerHierarchy &root = renderState.rootHierarchy();
  const RenderLayer &rootLayer = renderState.getLayerMustCheckIfValid(root.layerPath);
  NSMutableDictionary<NSString *, id> *const tree = [NSMutableDictionary dictionary];
  if (rootLayer.isValid()) {
    tree[@"root"] = DEMCPRenderLayerProperties(rootLayer, modelController);
  }
  tree[@"layers"] = _nodes(root.sublayers, nil, renderState, modelController);
  return tree;
}

/// The layers that changed after `since`, each with where it is.
static NSArray<NSDictionary<NSString *, id> *> *
_changedLayers(const RenderState &renderState, int64_t since, DEModelController *modelController)
{
  NSMutableArray<NSDictionary<NSString *, id> *> *const changed = [NSMutableArray array];
  renderState.enumerateRenderLayers(since, {}, [&changed, modelController](const RenderLayer &layer) {
    NSDictionary<NSString *, id> *const location =
      DEMCPLocationOfPatchPath([DEPatchIndexPathModel modelWithEnginePatchIndexPath:layer.layerPath], modelController)
      ?: @ {};
    [changed addObject:_layerEntry(layer, location, nil, YES, modelController)];
  });
  return changed;
}

@implementation DEMCPRenderTreeTool {
  DEDocumentController *_documentController;
}

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
{
  self = [super init];
  if (self) {
    _documentController = documentController;
  }
  return self;
}

- (NSString *)name
{
  return @"render_tree";
}

- (NSString *)toolDescription
{
  return @"Returns the layers the Viewer draws right now, with layout computed and loops and components resolved.\n"
         @"\n"
         @"- No arguments: the whole tree, front to back.\n"
         @"- `since`: only the layers that changed after an earlier `frame`.\n"
         @"\n"
         @"Reading the result: a property appears only when it differs from a new layer's, under its engine name. Position is relative to the parent.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"since" : @ {
        @"type" : @"integer",
        @"description" :
          @"An earlier `frame`. If layers were added or removed since, the whole tree comes back with `hierarchyChanged`; `restarted` means the prototype restarted after it."
      },
    },
    @"required" : @[ @"document" ],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  if (!sessionIdentifier) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:@"Missing `document`. Call list_documents for the open documents."]);
    return;
  }
  DEDocument *const document = DESafeCastToClass(
    [_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier], DEDocument);
  if (!document) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents "
                                                                   @"for the open documents.",
                                                                   sessionIdentifier]]);
    return;
  }
  NSNumber *const since = DESafeNumber(arguments[@"since"]);
  if (since && since.longLongValue < 0) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:@"`since` must be a `frame` from an earlier render_tree, 0 or more."]);
    return;
  }
  DEModelController *const modelController = document.modelController;
  DEMCPToolAnswer *const answer = [[DEMCPToolAnswer alloc] initWithCompletion:completion];
  [modelController requestViewerRenderStateWithCompletion:^(DERenderStateSnapshot *_Nullable snapshot) {
    if (!snapshot) {
      [answer answer:[DEMCPToolResult errorWithMessage:@"The Viewer is not running for this document."]];
      return;
    }
    NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
    result[@"document"] = sessionIdentifier;
    result[@"revision"] = @(modelController.revision);
    [result addEntriesFromDictionary:[DEMCPRenderTreeTool treeForRenderState:snapshot.renderState
                                                                       frame:snapshot.frameNumber
                                                                       since:since
                                                             modelController:modelController]];
    [answer answer:[DEMCPToolResult successWithJSONObject:result]];
  }];
  dispatch_after(
    dispatch_time(DISPATCH_TIME_NOW, kDEMCPRenderTreeTimeoutSeconds * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
      [answer answer:[DEMCPToolResult
                       errorWithMessage:[NSString stringWithFormat:@"The engine did not answer within %lld seconds.",
                                                                   kDEMCPRenderTreeTimeoutSeconds]]];
    });
}

+ (NSDictionary<NSString *, id> *)treeForRenderState:(const RenderState &)renderState
                                               frame:(int64_t)frame
                                               since:(nullable NSNumber *)since
                                     modelController:(DEModelController *)modelController
{
  DEReportMustFixIfNotMainThread();
  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  result[@"frame"] = @(frame);
  if (!since) {
    [result addEntriesFromDictionary:_fullTree(renderState, modelController)];
    return result;
  }
  const int64_t sinceFrame = since.longLongValue;
  if (sinceFrame > frame) {
    result[@"restarted"] = @YES;
    [result addEntriesFromDictionary:_fullTree(renderState, modelController)];
  } else if (renderState.rootHierarchy().recursiveChildAddedOrDeletedFrame > sinceFrame) {
    result[@"hierarchyChanged"] = @YES;
    [result addEntriesFromDictionary:_fullTree(renderState, modelController)];
  } else {
    result[@"changed"] = _changedLayers(renderState, sinceFrame, modelController);
  }
  return result;
}

@end

NS_ASSUME_NONNULL_END
