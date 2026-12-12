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

#import <Cocoa/Cocoa.h>
#import <EditorLib/DEEditorCreateBindingIntent.h>
#import <EditorUtils/DEConnectionDraggingTarget.h>
#import <Model/DEConnectionModel.h>
#import <Utils/DDefines.h>
#import <Utils/DPair.h>

@class DEConnectionsOverlaySurface;
@class DEInsertionModel;
@class DEPatchLibrary;
@class DEPortValuesManager;
@class DETypeInfo;

/**
 The connection manager now supports surfaces being able to snap.
 If this is the case, the target will be non-nil and the snappedWindowPoint
 will be adjusted to reflect where the connection should now render
 */
struct DEConnectionDragTargetResult {
  DEConnectionDraggingTarget *_Nullable target;
  // If this is CGPointZero it will be ignored and assume no snapping occurred
  CGPoint snappedWindowPoint = CGPointZero;
};

/**
 DEEditorConnectionSource can provide a method to configure what cursor is rendered
 during a drag operation, based on the current drag state. By default this should return
 DEEditorConnectionDragIconDefault.
 */
typedef NS_ENUM(NSUInteger, DEEditorConnectionDragIcon) {
  /// The default icon to show when dragging a connection
  DEEditorConnectionDragIconDefault,
  /// The icon to show when the intent is that something is going to be added after dragging
  DEEditorConnectionDragIconAdd,
};

#pragma mark - Protocols for connection drag/drop

/**
 Conform to this + register as a drag responder if this controller can initiate connection dragging
 */
@protocol DEEditorConnectionSource;

/**
 Conform to this + register if this controller is able to be a connection drag destination
 */
@protocol DEEditorConnectionTarget;

/*
 The flow of connection dragging:
 Let's call the initiating controller 'sender' and the drop target 'receiver'
     - Sender initiates a connection drag. The connection manager handles showing the visual connection as an overlay above the entire editor
     - Sender can update the start/end points of the connection during the gesture
          - When this happens, we enumerate all controllers registered as conforming to DEEditorConnectionDropTarget and see if the controller returns a valid instance of DEConnectionDraggingTarget
     - When the mouse is released, we see if we have a valid DEConnectionDraggingTarget:
          - YES: We pass this into the receiver, allowing the receiver controller a chance to show some UI or do some extra processing.
                 Once completed, the receiver will invoke -resolveConnectionDropWithTarget:(DEConnectionDraggingTarget *)target - NOTE that 'target' may have been mutated by 'receiver'
                 'sender' will receive an event with the DEConnectionDraggingTarget instance and gets a chance to mutate the graph with the connection
                 All other controllers will get a -cancelled event, allowing them to clean up state etc.
          - NO: We simply call the -cancel event on all the controllers, including the 'sender'
 */

NS_ASSUME_NONNULL_BEGIN

/**
 This manager is exposed through the editor and handles global connection dragging between surfaces of the app.
 This class also has methods for resolving a connection drag/drop and helper functions to create/delete connections in the app.

 Surfaces need to register as a potential connection drag/drop target to ensure they get the events.

 Connection dragging has the following logic:
    - The first editor surface over the drop target that returns a valid DEConnectionDraggingTarget will get a chance to handle the drop
    - All other editor surfaces will get a cancellation event
 */
@interface DEEditorConnectionManager : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a new connection manager.

 @param portValuesManager The port values manager so we can read and write values during connection creation operations if needed
 @return A new instance of the connection manager
 */
- (instancetype)initWithPortValuesManager:(DEPortValuesManager *)portValuesManager NS_DESIGNATED_INITIALIZER;

/**
 This is required but isn't passed into the constructor because the window is usually not created when this object is
 */
@property (nonatomic, weak) DEConnectionsOverlaySurface *overlayConnectionsSurface;

#pragma mark - Registering for connection events

/**
 Registers this controller as being able to initiate a connection drag gesture.

 @param controller The controller to register, it will be held weakly by this object
 */
- (void)registerConnectionSource:(id<DEEditorConnectionSource>)controller;

/**
 Registers this controller as a drop target. Meaning:
     - The controller will get a chance to return a DEConnectionDraggingTarget during the gesture so we know if the connection is valid
     - Upon a valid drop, the controller will get one last chance to show UI/update the DEConnectionDraggingTarget instance.
     - Once the controller marks the drop as being completed, the initiating controller will get the DEConnectionDraggingTarget instance and can perform the connection
 either a valid DEConnectionDraggingTarget or nil if this connection drop isn't valid

 @param controller The controller to register, it will be held weakly by this object
 */
- (void)registerConnectionTarget:(id<DEEditorConnectionTarget>)controller;

#pragma mark - Connection Dragging

/**
 Returns YES if there is an active connection drag gesture in progress
 */
@property (nonatomic, readonly) BOOL isDraggingConnection;

/**
 Used to 'peek' at the current/potential drag target. This instance may change if the gesture continues
 */
@property (nullable, nonatomic, readonly, strong) DEConnectionDraggingTarget *currentConnectionDraggingTarget;

/**
 Gets the type (or nil if filtering isn't required) of the origin port/target that initiated this connection drag
 */
@property (nullable, nonatomic, readonly, strong) DETypeInfo *currentConnectionDraggingOriginType;

/**
 Begins a new connection drag event. The connection will be rendered automatically in the overlay.
 This event is usually triggered by an NSPanGestureRecognizer and the window point can be deduced from the gestures view

 @param source The controller invoking this connection drag event
 @param windowPoint The current window coordinate to start dragging from.
 @param normalColor The color to draw the connection when there is no valid drag target
 @param validColor The color to draw the connection when the mouse is over a valid connection drag target (e.g. another port)
 @param originType The (optional) type of the origin port/initiator. This may be used to filter by types, but isn't required
 */
- (void)beginConnectionDraggingFromSource:(id<DEEditorConnectionSource>)source
                              windowPoint:(CGPoint)windowPoint
                              normalColor:(NSColor *)normalColor
                         validTargetColor:(NSColor *)validColor
                               originType:(nullable DETypeInfo *)originType;

/**
 This can be called to update the initial point of the connection in response to things like the viewport scrolling

 @param windowPoint The current window coordinate to start dragging from.
 */
- (void)updateConnectionStartPointWithWindowPoint:(CGPoint)windowPoint;

/**
 This should be called periodically to allow the connection a chance to update to the current mouse position.
 If the connection drag was triggered by an NSPanGestureRecognizer, then call this when the gesture state is 'changed'
 */
- (void)updateConnectionDragging;

/**
 This should be called to finish the connection drag gesture, whether over a valid drop target or not.
 Calling this will tell all registered controllers to either cancel or (if the controller is the drop target) to create the new connections.

 If Shift is currently held down when this method is called, then a new connection from the same origin will be created.
 This allows people to hold shift and create many connections from a single target!

 @return YES or NO depending on if another connection drag event is eventually going to be triggered by calling this (e.g. if Shift is down)
 */
- (BOOL)finishConnectionDragging;

/**
 Ends dragging, resets all state, and doesn't notify of any valid events
 */
- (void)cancelConnectionDragging;

/**
 The drop target should call this method after

 @param target The final resolved target. This can be nil, in which case the connection drag event will be aborted.
 */
- (void)resolveConnectionDropWithTarget:(nullable DEConnectionDraggingTarget *)target;

#pragma mark - Taking Action Around Connections

/**
 Returns an insertion model with the specified connections deleted.

 @param connections The connections to delete.
 @param current The current container insertion model (usually from self.editor.currentContainerInsertionModel)
 @return An insertion model with the connections removed.
 */
- (DEInsertionModel *)removeConnections:(NSArray<DEConnectionModel *> *)connections
                  currentInsertionModel:(DEInsertionModel *)current;

/**
 Create a new binding from a port to a layer port. Before calling this you should verify with the intent that the binding doesn't already exist

 @param intent The intent object with information to create the binding
 @param position The position of where the binding patch will be inserted into the patch editor
 @param patchLibrary The current container library so we can find binding patches to insert
 @return An insertion model with the new binding inserted and focused
 */

- (DEInsertionModel *)createBindingWithIntent:(DEEditorCreateBindingIntent *)intent
                                     position:(CGPoint)position
                                 patchLibrary:(DEPatchLibrary *)patchLibrary;

@end

#pragma mark -

// Both protocols below conform to this so we can simply cast to this for cleanup events
@protocol DEEditorConnectionDragCleanup
/**
 This will be called for both drag initiators and drop targets right at the end of event dragging.
 If Shift is held and multiple drag events occur then this will only be called ONCE - right at the end when shift is no longer held

 @param manager The current connection manager
 */
- (void)connectionManagerEndedConnectionDragging:(DEEditorConnectionManager *)manager;

/**
 This is slight different than above. It will only be called if we end dragging without a target. The method -connectionManagerEndedConnectionDragging
 will *always* be called for cleanup but this can be used to decide if dragging to an empty area should trigger an event
 */
- (void)connectionManagerEndedDraggingWithoutTarget:(DEEditorConnectionManager *)manager;
@end

#pragma mark - DEEditorConnectionSource

@protocol DEEditorConnectionSource <DEEditorConnectionDragCleanup>

- (BOOL)connectionManagerCanBegin:(DEEditorConnectionManager *)manager;

/**
 This is called after the drop controller gets a final chance to update the drop target. This will ONLY be called if we get a valid drop target,
 otherwise the cancel method above will be called

 @param manager The current connection manager
 @param target The connection drag target that we now need to process and make connections to
 */
- (void)connectionManager:(DEEditorConnectionManager *)manager
  didResolveConnectionDropWithTarget:(DEConnectionDraggingTarget *)target;

/**
 This is called as the drag occurs, and allows the calling surface a chance to configure how the cursor is rendered during the drag operation.
 This allows callsites to reflect intent before events such as -connectionManagerEndedDraggingWithoutTarget are called, allowing the user
 to understand what will happen in those situations.
 */
- (DEEditorConnectionDragIcon)connectionManager:(DEEditorConnectionManager *)manager
       dragIconToShowForCurrentConnectionTarget:(DEConnectionDraggingTarget *)target;

@end

#pragma mark - DEEditorConnectionTarget

@protocol DEEditorConnectionTarget <DEEditorConnectionDragCleanup>

/**
 Consumers should override this and return a valid target if the location is determined to be over a valid connection target

 @param manager The current connection manager
 @param locationInWindow This is the position of the mouse in the editor window coordinate space
 @param lastTargetResult This is passed in so the callsite can workout if the target has changed during this event
 @return Either a valid target or nil, if nothing is currently under the mouse position and an adjusted location to render
 the connection in case snapping occurs.
 */
- (DEConnectionDragTargetResult)connectionManager:(DEEditorConnectionManager *)manager
                draggingTargetForLocationInWindow:(CGPoint)locationInWindow
                                 lastTargetResult:(nullable DEConnectionDraggingTarget *)lastTargetResult;

/**
 This will be called when the connection gesture ends while we have a valid drop target. The controller implementing this now has a chance to perform additional
 logic (such as showing some UI) before calling -resolveConnectionDropWithTarget with either a valid target, or nil to cancel the connection drop.
 If no extra work needs to occur, the controller can simply call [manager resolveConnectionDropWithTarget:target];

 @param manager The current connection manager
 @param target The current connection drop target
 */
- (void)connectionManager:(DEEditorConnectionManager *)manager
  didCompleteConnectionDragGestureWithTarget:(DEConnectionDraggingTarget *)target;

@end

NS_ASSUME_NONNULL_END
