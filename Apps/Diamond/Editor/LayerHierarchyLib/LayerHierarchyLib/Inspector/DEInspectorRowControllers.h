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

#import <Inspector/DEInspectorRow.h>
#import <Inspector/DEInspectorRowProtocol.h>
#import <LayerHierarchyLib/DEInspectorBindingInfoModel.h>
#import <Model/DECanvasEditorPropertyType.h>
#import <Model/DEResourceType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEColorUsageStyleAndModel;
@class DEDeviceInfo;
@class DEPatchContainer;
@class DEPortBindingModel;
@class DEPortModel;
@class DEResourceInfo;
@class DEResourceManager;
@class DETextStyleConfigModel;
@class DETypeInfo;
@class DEValue;
@protocol DEInspectorLayerPortLayoutInfoProvider;
@protocol DECurrentContainerProvider;

@protocol DEInspectorRowController <NSObject>

/**
 Implementations should lazily create their row and hold a strong referecne to it. Rows are not recycled or reused as
 we scroll the inspector.
 */
@property (nonatomic, readonly, strong) __kindof NSView<DEInspectorRow> *row;

@property (nonatomic, readonly, copy) NSArray<NSView *> *keyViews;

@end

/**
 Protocol to allow us to update some UI based on conditions (e.g. enabling/disabling components of a port)
 */
@protocol DEInspectorRowControllerSubportValueDataSource <NSObject>

/**
 Given a port value, this gives the inspector a chance to display a different value (per component) and also enable/disable editing on the value.
 This is primarily used right now to show "Auto" for X and Y when a layer is in layout with relative positioning.

 @param port The original port that the value came from
 @param value The original value (whole port value, NOT the component value)
 @param component The component we want to check
 @param componentCount The number of components this vector has
 @param multipleSelection Pass YES here if there are multiple layers selected. This can affect what value we want to show
 @param outValueIsEditable This boolean, if passed, is set to YES or NO based on if the inspector should allow editing of this value
 @return A new value that should be displayed for the specified component, e.g. this may be a string value showing "Auto"
 */
- (DEValue *)valueToDisplayForPort:(DEPortModel *)port
                             value:(DEValue *)value
                         component:(NSUInteger)component
                    componentCount:(NSUInteger)componentCount
                 multipleSelection:(BOOL)multipleSelection
                   valueIsEditable:(BOOL *)outValueIsEditable;
@end

/**
 Protocol to allow row controls to get access about the patches/row representing a port
 */
@protocol DEInspectorRowControllerPatchInformationDelegate <DEInspectorLayerPortLayoutInfoProvider>
- (DEPatchContainer *)currentContainer;
- (NSArray<DEValue *> *)selectedDesignSystemValues;
- (NSArray<DEValue *> *)selectedTextStyleValues;
- (DEDeviceInfo *)device;
- (BOOL)selectedPatchesSupportAspectRatioConstraining;
- (BOOL)canEditCurrentContainer;

@end

@protocol DEInspectorPortRowController <DEInspectorRowController, DEInspectorRowDelegate>

/**
 Helper object to answer multiple selection binding questions
 */
@property (nonatomic, strong) DEInspectorBindingInfoModel *bindingInfo;

@property (nonatomic, readonly, assign) DECanvasEditorPropertyType canvasEditorDataProperty;

@property (nonatomic, weak) id<DEInspectorRowControllerSubportValueDataSource> subportValueDataSource;

@property (nonatomic, weak) id<DEInspectorRowControllerPatchInformationDelegate> patchInfoDelegate;

/**
 Set immediately before -onPortsChange. Valid for the lifetime of the row controller.
 We could require you implement this and copy/assign the port before configuring the row, but I think this it's a little
 terser to keep this an -onPortsChange separate given then number of row controllers we have.
 */
@property (nonatomic, copy) NSArray<DEPortModel *> *ports;

/**
 Row controllers can override this if they want to handle multiple selection themselves. Returning YES here means that -onValueChange will NEVER get called and -onValuesChange
 will be the called with all values, even if they are exactly the same. The row controller can then diff the values itself and work out what the show in the UI etc.

 @return YES or NO depending on if this row controller wants to handle multiple selection entirely
 */
- (BOOL)rowControllerHandlesMultipleSelection;

/**
 You need to build up the correct views to display the row's value.
 Then call -[DEInspectorRow setValues:]
 */
- (void)onPortsChange;

/**
 Called with nonnull value. It might be the default value for the port.
 You can be sure here that you're getting a DEValue of the right type.
 */
- (void)onValueChange:(DEValue *)value;

/**
 The multiple-selection version of the above.

 Called with nonnull, non-empty dictionary. It might be the default value for the port.
 You can be sure here that you're getting a DEValue of the right type.
 You can be sure that the portID maps to ports the row controller knows about.

 GIANT NASTY CAVEAT: The row controller knows about the *base* port of the combiner stack, not the
 port at the top of the combiner stack. These values are the correct values to show, but the portIDs are
 for the *base* port of the stack. Only DEInspectorViewController (currently) knows about the port at
 the top of the stack.
 */
- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values;

/**
 If a row controller is passed 1 (or multiple) null values, then this setter will be called.
 The UI should show an empty/null state in these cases
 */
- (void)onNullValueChange;

/**
 Configure the look of the row: bound rows are rendered in blue. This is called immediately after bindingInfo is set.
 */
- (void)onPortBindingsChange;

/**
 When port rows are shown in the canvas inspector for "Animated Layers", we don't show the blue buttons for publishing
 port bindings. They're already bound.
 */
@property (nonatomic, assign) BOOL canPublishPortBindings;

/**
 Set before -onParentLayoutEnabledChange. Valid for the lifetime of the row controller. This can be used to enable/disable layout specific
 properties in inspector row controllers. This will be called AFTER the port, bindings and values have been set on the row controller
 */
@property (nonatomic, assign) BOOL parentLayoutEnabled;

- (void)onParentLayoutEnabledChange;

@end

/**
 * If a row controller has opted in to handling multiple selection logic by returning YES from rowControllerHandlesMultipleSelection
 * then these can be used to apply multiple values after the row controller has mutated the values
 */
@interface NSObject (DEInspectorRowControllerCustomMultipleSelectionHandlers)
- (void)onValuesChanged:(NSDictionary<NSNumber *, DEValue *> *)values
          rowController:(id<DEInspectorPortRowController>)rowController;

// This is the vector based version of the above
- (void)onValuesChanged:(NSDictionary<NSNumber *, DEValue *> *)values
           subportIndex:(NSUInteger)subportIndex
          rowController:(id<DEInspectorPortRowController>)rowController;
@end

@interface NSObject (DEInspectorRowControllerPortPublishActions)
- (void)onPublishPortForRowController:(id<DEInspectorPortRowController>)rowController;
- (void)onUnpublishPortForRowController:(id<DEInspectorPortRowController>)rowController;
- (void)onPublishSubport:(NSUInteger)subportIndex rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onUnpublishSubport:(NSUInteger)subportIndex rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onLabelClickForRowController:(id<DEInspectorPortRowController>)rowController;
- (void)onValueClickForRowController:(id<DEInspectorPortRowController>)rowController;
- (void)onSubportClick:(NSUInteger)subportIndex rowController:(id<DEInspectorPortRowController>)rowController;
@end

/**
 Most of the implementations of DEInspectorRowDelegate are identical, so that's what the superclass is for.
 */
@interface DEInspectorAbstractPortRowController : NSResponder <DEInspectorPortRowController, DEInspectorRowDelegate> {
@protected
  DEInspectorRow *_row;
}

- (instancetype)init NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, copy) NSArray<DEPortModel *> *ports;
@property (nonatomic, copy) NSArray<NSNumber *> *portIDs;
@property (nonatomic, copy) NSDictionary<NSNumber *, DEPortBindingModel *> *bindingsByPortId;

/**
 Helper object to answer multiple selection binding questions
 */
@property (nonatomic, strong) DEInspectorBindingInfoModel *bindingInfo;
@property (nonatomic, assign) BOOL parentLayoutEnabled;
@property (nonatomic, readonly) DETypeInfo *typeInfo;
@property (nullable, nonatomic, weak) id<DEInspectorRowControllerSubportValueDataSource> subportValueDataSource;
@property (nullable, nonatomic, weak) id<DEInspectorRowControllerPatchInformationDelegate> patchInfoDelegate;
@property (nonatomic, readonly) DEValue *defaultValue;
@property (nonatomic, assign) BOOL canPublishPortBindings;
@property (nonatomic, readonly) BOOL isEditable;

@end

@interface NSObject (DEInspectorActions)
- (void)onColorChange:(NSColor *)color rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onGradientColorChange:(DEValue *)value rowController:(id<DEInspectorPortRowController>)rowController;
@end

@class DEEditor;

D_FINAL_CLASS
@interface DEInspectorColorRowController : DEInspectorAbstractPortRowController

/// The editor is needed for document gradient operations (save, delete, retrieve).
@property (nullable, nonatomic, weak) DEEditor *editor;

@end

@interface NSObject (DEInspectorFontActions)
- (void)onFontNameChange:(NSString *)fontName rowController:(id<DEInspectorPortRowController>)rowController;
@end

D_FINAL_CLASS
@interface DEInspectorFontRowController : DEInspectorAbstractPortRowController
@end

@interface NSObject (DEInspectorAnchorActions)
- (void)onAnchorPointChange:(const CGPoint &)point rowController:(id<DEInspectorPortRowController>)rowController;
@end

D_FINAL_CLASS
@interface DEInspectorAnchorRowController : DEInspectorAbstractPortRowController
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithSupportForUpdatePosition:(BOOL)updatePostion NS_DESIGNATED_INITIALIZER;
@end

D_FINAL_CLASS
@interface DEInspectorSoundRowController : DEInspectorAbstractPortRowController
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithResourceManager:(DEResourceManager *)resourceManager NS_DESIGNATED_INITIALIZER;
@end

@interface NSObject (DEInspectorMediaActions)
- (void)onMediaDoubleClickOfType:(DEResourceType)resourceType
                   rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onDeleteMediaForRowController:(id<DEInspectorPortRowController>)rowController;
- (void)onMediaUpdatedWithURL:(NSURL *)URL
           sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
                rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onMediaUpdatedWithData:(NSData *)data
                        ofType:(NSString *)type
            sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
                 rowController:(id<DEInspectorPortRowController>)rowController;
- (NSArray<NSString *> *)validPastedDataContentTypesForMediaPreview;
- (NSArray<NSString *> *)validFileExtensionsForMediaPreviewOfType:(DEResourceType)type;
@end

D_FINAL_CLASS
@interface DEInspectorMediaRowController : DEInspectorAbstractPortRowController
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithResourceManager:(DEResourceManager *)resourceManager NS_DESIGNATED_INITIALIZER;
@end

@interface NSObject (DEInspectorPulseActions)
- (void)onPulse:(BOOL)selected rowController:(id<DEInspectorPortRowController>)rowController;
@end

D_FINAL_CLASS
@interface DEInspectorPulseRowController : DEInspectorAbstractPortRowController
@end

@interface NSObject (DEInspectorCheckboxActions)
- (void)onCheckboxChange:(BOOL)selected rowController:(id<DEInspectorPortRowController>)rowController;
@end

D_FINAL_CLASS
@interface DEInspectorCheckboxRowController : DEInspectorAbstractPortRowController
@end

@interface NSObject (DEInspectorEnableLayoutActions)
- (void)onLayoutEnabledChange:(BOOL)selected rowController:(id<DEInspectorPortRowController>)rowController;
@end

D_FINAL_CLASS
@interface DEInspectorEnableLayoutRowController : DEInspectorAbstractPortRowController
@end

@interface NSObject (DEInspectorEnumActions)
- (void)onEnumChange:(NSInteger)value rowController:(id<DEInspectorPortRowController>)rowController;
@end

D_FINAL_CLASS
@interface DEInspectorEnumerationRowController : DEInspectorAbstractPortRowController
D_INIT_AND_NEW_UNAVAILABLE
@end

@interface NSObject (DEInspectorLayerIDActions)
- (void)onLayerIDChange:(id)unstructured rowController:(id<DEInspectorPortRowController>)rowController;
@end

D_FINAL_CLASS
@interface DEInspectorLayerIDRowController : DEInspectorAbstractPortRowController
D_INIT_AND_NEW_UNAVAILABLE;
- (instancetype)initWithCurrentContainerProvider:(id<DECurrentContainerProvider>)currentContainerProvider
  NS_DESIGNATED_INITIALIZER;
@end

D_FINAL_CLASS
@interface DEInspectorPathRowController : DEInspectorAbstractPortRowController
@end

D_FINAL_CLASS
@interface DEInspectorTextAttributesRowController : DEInspectorAbstractPortRowController
@end

D_FINAL_CLASS
@interface DEInspectorLayerEffectsRowController : DEInspectorAbstractPortRowController
@end

D_FINAL_CLASS
@interface DEInspectorRawDataRowController : DEInspectorAbstractPortRowController
@end

@interface NSObject (DEInspectorTextActions)
- (void)onBeginEditingForRowController:(id<DEInspectorPortRowController>)rowController;
- (void)onValueChange:(DEValue *)value rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onValueChange:(DEValue *)value
        rowController:(id<DEInspectorPortRowController>)rowController
                range:(NSRange)range;
- (void)onEndEditingForRowController:(id<DEInspectorPortRowController>)rowController;
@end

@interface NSObject (DEInspectorTextStyleAction)
- (void)onDesignSystemChange:(NSString *)designSystemIdentifier
                 forPlatform:(NSString *)platform
               rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onTextStyleChange:(DETextStyleConfigModel *)textStyleModel
           inDesignSystem:(NSString *)designSystem
            rowController:(id<DEInspectorPortRowController>)rowController;
- (void)onColorStyleChange:(DEColorUsageStyleAndModel *)colorStyleModel
               forPlatform:(NSString *)platform
             rowController:(id<DEInspectorPortRowController>)rowController;
- (DEValue *)designSystemValue;
@end

@interface NSObject (DEInspectorSizeActions)
- (void)onConstrainAspectRatioChange:(BOOL)constrainAspectRatio
                    forRowController:(id<DEInspectorRowController>)rowController;
- (void)onSizeChanged:(NSDictionary<NSNumber *, DEValue *> *)values
         subportIndex:(NSUInteger)subportIndex
        rowController:(id<DEInspectorPortRowController>)rowController;
@end

NS_ASSUME_NONNULL_END
